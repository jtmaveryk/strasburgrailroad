# H and B while driving

The Studio driver selected forward with the cab buttons and applied one notch of power. While moving, the driver held H, tapped B, released H, tapped B again and reduced power to zero with the cab button. The same sequence ran in reverse before dismounting.

Each row shows signed speed along the track at the first four checks in studs/s. The last column shows remaining speed after the stop. The train can still be accelerating during the first reading.

| Locomotive | Direction | Start | H and bell | Bell only | Both off | Stopped |
|---|---|---:|---:|---:|---:|---:|
| SRC 90 Present Day | Forward | 7.18 | 7.19 | 7.19 | 7.19 | 0.01 |
| SRC 90 Present Day | Reverse | -7.18 | -7.18 | -7.19 | -7.19 | 0.01 |
| N&W Class J #611 | Forward | 8.68 | 8.68 | 8.69 | 8.70 | 0.00 |
| N&W Class J #611 | Reverse | -8.70 | -8.71 | -8.70 | -8.70 | 0.00 |
| PRR 9331 | Forward | 5.42 | 5.34 | 5.33 | 5.29 | 0.02 |
| PRR 9331 | Reverse | -5.55 | -5.45 | -5.42 | -5.31 | 0.01 |

All six runs retained their direction, target speed, drive motor commands and player ownership. The H and B events sent no power packets. The server observed the expected whistle or horn, bell and any fitted whistle particles and swing commands. The driver dismounted cleanly in each cab.

These runs use one local driver. They verify the reported control and playback states. They cannot establish audio quality or sound levels on another device.

[Keyboard coverage](KEYBOARD.md) · [Raw observations](../../benchmarks/mesh/keys-moving.json) · [Instrument check](../../benchmarks/mesh/MovingSignal.luau) · [Cab buttons](../../benchmarks/mesh/CabPanel.luau)
