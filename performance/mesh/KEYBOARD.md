# PC cab keys

While driving, hold **H** for the whistle and release to stop. On the four engines with a horn and no steam whistle, H operates the horn. Press **B** to start an equipped bell and press it again to stop it. The original controls still work. Whistle samples keep their original duration and loop settings.

The server registered H for 65 steam whistles and four horns. B operates 56 mechanical bell switches and nine sound-based bells. Four models have only muted bell references. The [equipment list](keyboard.csv) matches the key assignments observed after spawning each of the 69 locomotives.

## Occupied driver trials

The Studio keyboard sent H down, B, H up and B. We checked each resulting sound state, any whistle particles and both swing scripts where fitted. The test then activated the controls again and dismounted the player. The throttle stayed at zero.

| Train | H | B | Stopped on exit |
|---|---|---|---|
| stock-001 · N&W 475 (Excursion Livery W/ Whitewalls) | Whistle | Swinging bell | Yes |
| stock-041 · N&W Class J #611 | Whistle | Bell sound | Yes |
| stock-053 · PRR 9331 | Horn | Bell sound | Yes |
| stock-057 · Percy | Whistle | Unavailable | Yes |
| stock-083 · SRC 90 Present Day | Whistle | Swinging bell | Yes |

With No. 90, pressing the button and H together kept the whistle active until both were released in either order. The vacant cab received two test requests and ignored them. In No. 90 and PRR 9331 a local text box took focus while H was held. The sound stopped, the field accepted hb and neither key sent another cab command. No chat message was sent.

The inspection checked Studio playback state, volume settings, emitters and bell motion commands. Hearing the sound on another device depends on the asset and the listener. No muted ID was restored.

[Keys while driving](KEYS-MOVING.md) · [Driver test data](../../benchmarks/mesh/keyboard.json) · [Server checks](../../benchmarks/mesh/SignalCheck.luau) · [Key listener](../../src/StockKeys.client.luau) · [Cab controller](../../src/StockControls.luau)
