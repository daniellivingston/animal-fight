# Online play

Two players, two devices, no game server. The fight runs over a direct WebRTC data channel. Only the first handshake needs help from outside.

## The parts

```mermaid
flowchart LR
    subgraph A[Host, player 1]
        MA[Match] --> OA[OnlineSession] --> RA[RollbackSession]
        RA --> SA[FightSimulation]
    end
    subgraph B[Guest, player 2]
        MB[Match] --> OB[OnlineSession] --> RB[RollbackSession]
        RB --> SB[FightSimulation]
    end
    OA -. "sealed handshake, a few hundred bytes" .-> Q[(public MQTT brokers)]
    Q -.-> OB
    OA -. "what's my address?" .-> T[(STUN)]
    OB -.-> T
    RA <== "inputs, 1.4-2 kB/s each way" ==> RB
```

| Class (`net/`) | Job |
|---|---|
| `OnlineSession` | The match from finding each other to leaving: the room, rounds, reconnecting |
| `RollbackSession` | Keeps two `FightSimulation`s in step. Knows nothing about WebRTC |
| `RtcLink` (a `NetLink`) | One WebRTC data channel: unordered, never retransmitted |
| `ConnectionInfo` | A session description (SDP) with its addresses, cut from about 1000 to 60-100 bytes |
| `RoomCode`, `Rendezvous`, `MqttClient` | Meeting by a short code through public brokers |
| `NetConfig` | Brokers, STUN servers and the protocol version |
| `WebPage` | The browser page's address (remembers the room), clipboard and text dialogs |

`FightSimulation` (in `match/`) is the one place with the rules of a fight. Training, online play and the tests all run it.

## Finding each other

WebRTC can't start from nothing: both sides must first swap a description (keys and addresses). It doesn't fit in a code short enough to read out, so a short code can only name a *place to meet*.

**Room code** (six letters without I and O, 190 million codes). Both devices derive three things from it, slowly on purpose (SHA-256 over 4 MiB): a topic name, an encryption key and a signing key. They swap sealed descriptions on that topic, on three public MQTT brokers at once. One working broker is enough.
The brokers see a random topic and encrypted bytes. The code never leaves the devices. It's short, so somebody determined who records the brokers could work it out, and see both network addresses. That's accepted for a game among friends.

```mermaid
sequenceDiagram
    participant H as Host
    participant Q as MQTT brokers
    participant G as Guest
    H->>Q: subscribe topic/host
    G->>Q: subscribe topic/guest
    loop every 1.5 s until answered
        G->>H: JOIN (attempt n)
    end
    H->>G: OFFER (again whenever it finds another address)
    G->>H: ANSWER (likewise)
    H-->>G: direct connection (ICE, DTLS, SCTP)
    loop every 0.2 s in the room
        G->>H: HELLO: versions, character, ready?
        H->>G: HELLO: the same, stage, rules
    end
    Note over H,G: both are ready
    H->>G: START: round, both characters, stage, rules
    Note over H,G: brokers disconnected, inputs flow
```

**In the room**, both sides repeat a HELLO every 0.2 s: who they are, their fighter, whether they're ready for the round after number *n*, and (the host's counts) the stage and the rules. A round is a vote, the first one too. When the host is ready and hears that the guest is, it sends START. A wish is forgotten after 1.2 s of silence, and doesn't count if it's about an earlier round. Whoever goes off to pick another fighter or stage takes it back.

**Leaving.** The room belongs to the host. When the guest leaves, or is gone for a minute, it stays open under the same code (`OnlineSession.interrupted`). When the host leaves, it closes (`ended`).

**What can't work:** two devices behind strict ("symmetric") NATs, which some mobile carriers use, can't reach each other directly. That needs a TURN relay, and those cost money to run. If you have one, add it to `NetConfig.ICE_SERVERS`. Without one, the menu suggests Wi-Fi after two failed attempts.

The two players learn each other's IP address, as in any peer-to-peer game.

## Rollback

Waiting for the other player's input would make a 200 ms connection feel like playing underwater. Instead each device guesses it (they keep holding what they held) and corrects itself:

```
frame              100   101   102   103   104   105
their real input    →     →     jump  →     →     →
we simulated with   →     →     →     →     →            guess: still →
packet with frame 102 arrives during 105:
  load the snapshot from the start of 102, replay 102-104 with the jump, go on with 105
```

- **Input delay.** Your own input also waits 2-6 frames, on both devices. 2 frames hide a round trip of about 30 ms completely. It grows only once more than 5 frames would need correcting.
- **Prediction limit.** At most 12 frames, then the fight waits. Devices that need more than 9 ms for that predict fewer, down to 7.
- **Loss costs nothing extra.** Every packet repeats all inputs the other side hasn't confirmed, run-length encoded. Nothing is ever retransmitted.
- **Clocks.** Each side reports how far ahead it is. Half the difference is the real gap, whatever the latency. The one ahead skips a tick now and then.
- **Seeing it.** A corrected fighter glides to its new place over a few frames (`Fighter.visual_offset`), unless it's over 3 m off. Hit flashes and KO bursts don't repeat when frames are replayed.

### When the two copies differ

Rollback needs both devices to compute the same fight. GDScript floats and Jolt nearly do: in 24 random fights (28,800 frames), native x86-64 and WebAssembly had bit-identical states at 70 of 72 checkpoints and equal checksums at all 72. ARM hasn't been measured.

So the host is the referee. Both send a checksum every 16 frames, and if they differ, the host sends its compressed state and the guest continues from it.

`GameFingerprint` keeps devices with different stats or moves from playing each other. **Raise `NetConfig.PROTOCOL` when simulation code or packets change.** Browsers cache old versions.

## Dropped connections

After 1 s of silence the banner says so. After 3 s the fight counts as interrupted, and both sides return to the room and connect again, while the old connection may still recover. The round continues where it stopped. After 60 s it's over.
A reloaded browser page returns to its room through the address (`#room=CODE`), also the host's. Its fight is lost: the other side notices the new id in HELLO, and both are back in the room.

## Measurements

Simulated network, 1800 frames of random inputs per case (`_test_online_connections`):

| Connection | Round trip | Loss | Speed | Input delay | Rollback average / longest |
|---|---|---|---|---|---|
| Wi-Fi | 55 ms | 0 | 100% | 2 | 1.0 / 1 |
| 4G | 134 ms | 2%, bursts | 99.9% | 2 | 2.1 / 6 |
| Bad mobile | 268 ms | 6%, bursts | 99.2% | 6 | 2.6 / 12 |
| Awful mobile | 403 ms | 12%, bursts | 92.7% | 6 | 6.7 / 12 |
| Satellite | 541 ms | 2%, bursts | 96.8% | 6 | 10.0 / 12 |

(Loss is the chance that a burst starts; within one, 30-60% of packets go missing.)

The real WebRTC stack over a UDP proxy with the same three mobile settings connected in 2.6-3 s, 3 s and 6-11 s, and recovered from cuts of 5 and 8 s within 2-11 s.

One simulated frame costs about 0.08 ms native and 0.2-0.4 ms in the browser on a desktop-class CPU. No real phone has been measured. The training overlay (F2) shows a device's numbers.

## Adding things

- **New state in `Fighter` or a `FighterState`** must be saved and restored: `Fighter.save_state()`, or `save_fields()` / `load_fields()` of the state. New states also go into `FighterStateCodec`. `_test_rollback_restores_everything` replays random fights and fails when something is missing.
- **Projectiles** are saved with the fighter they belong to: who fired it with which move, where it is, its speed, age and strength. Its `id` stays the same through a rollback, so its picture doesn't blink.
- **Stage hazards** save integer counters through `StageHazard.save_state()`. Timed hazards save four counters by default; Himalayan Ridge also saves the claimed cornice and each player's hold progress. Ground and wind are worked out from the counters, which are the second to last entry of a snapshot. The host's stage, hazard switch and rules travel in START.
- **The match** itself (phase, frame of the phase, clock, sudden death, winner) is the last entry. Whether fighters are locked and where the blast zone stands are worked out from it. The results only show 130 frames after the end, long after both devices have confirmed it.
- **Randomness in the simulation** has to come from saved state, never `randf()`.
- **Effects and sounds** set off by the simulation happen again when frames are replayed. Check how `Fighter._announce_hit()` avoids it.

## Trying it

- **Native builds** (desktop, Android, iOS) need the WebRTC extension: `tools/get_webrtc_native.sh` puts it in `addons/` (git-ignored, 88 MB). The browser has its own WebRTC.
- **On one machine:** run a broker with a WebSocket listener, for example mosquitto with `listener 9001` and `protocol websockets`. Then start debug builds with `-- --broker=ws://127.0.0.1:9001`, or open the Web build with `?broker=ws://127.0.0.1:9001`. This also turns STUN off.
- **Tests:** the suite covers rollback on simulated networks. With the extension installed it also runs a whole online session over real WebRTC, using a tiny broker of its own.
