# Studio paths and Rojo pilot

The project targets place `5690559708` in group `445190`. Confirm the open place before any edit. The table below comes from [save 6185](../benchmarks/engineer/keycaps.json). Its paths are historical examples, not a live audit. Later additions need fresh measurements.

## Build an isolated sample

With the Rojo 7 CLI installed, run from the repository root in PowerShell.

```powershell
New-Item -ItemType Directory -Force build | Out-Null
rojo build pilot.project.json -o build/StrasburgPilot.rbxlx
```

Open the output as a separate local place. Inspect ServerScriptService for the StockPreview and StockRig ModuleScripts. Both were single-instance matches in the saved inventory and their local fingerprints matched at import. The sample contains no train, map or running entry point.

The [project](../pilot.project.json) allows only place ID 0 and ignores unknown instances. Use offline builds only. Never serve this file into Team Create. Before expanding it, confirm the live class, full path, source, children and number of copies in a disposable duplicate. Recheck the target for concurrent changes and review the proposed diff before applying anything. See the [Rojo project format](https://rojo.space/docs/v7/project-format/).

## Recorded source locations

A row with several copies shows just one example. Mapping a single instance cannot update the entire set.

| Source | Example Studio path | Copies at save 6185 |
| --- | --- | ---: |
| [Badge.server.luau](../src/Badge.server.luau) | `Workspace.Badge Giver (open me).Script (click me)` | 2 |
| [BlinkScript.server.luau](../src/BlinkScript.server.luau) | `Workspace.Man Made Objects.Signal.MasterScript.BlinkScript` | 1 |
| [Cab.client.luau](../src/stock/Cab.client.luau) | `ServerStorage.RailroadStock.PRR 9331.Body.GUI Drive.Drive.Car.Frame.LocalScript` | 69 |
| [ChatTag.client.luau](../src/ChatTag.client.luau) | `StarterPlayer.StarterPlayerScripts.ChatTag` | 1 |
| [CrossingOccupancy.server.luau](../src/CrossingOccupancy.server.luau) | `Workspace.Man Made Objects.Railroad Crossing Signal (w/Gate).CrossingOccupancy` | 4 |
| [EngineerCab.client.luau](../src/stock/EngineerCab.client.luau) | `ServerStorage.RailroadStock.90 (Engineer V2).Model.Locomotive.GUI Drive.Drive.Car.Frame.LocalScript` | 1 |
| [EngineerEffects.client.luau](../src/EngineerEffects.client.luau) | `StarterPlayer.StarterPlayerScripts.EngineerEffects` | 1 |
| [FlasherCircuitControl.server.luau](../src/FlasherCircuitControl.server.luau) | `Workspace.Man Made Objects.Railroad Crossing Signal (w/Gate).ControlBox.FlasherCircuit.FlasherCircuitControl` | 4 |
| Foliage.client.luau (historical) | `StarterGui.Foliage Hider.Frame.ImageButton.LocalScript` | 1 |
| [FreecamScript.client.luau](../src/FreecamScript.client.luau) | `StarterGui.Freecam.FreecamScript` | 1 |
| [Lamps.server.luau](../src/Lamps.server.luau) | `Workspace.Man Made Objects.Railroad Crossing Signal (w/Gate).Crossing Lights.Lights.Controller` | 8 |
| [Loading.client.luau](../src/Loading.client.luau) | `StarterGui.ScreenGui.LocalScript` | 1 |
| [MainController.server.luau](../src/MainController.server.luau) | `Workspace.Man Made Objects.Railroad Crossing Signal (w/Gate).ControlBox.MainController` | 4 |
| [NightLighting.client.luau](../src/NightLighting.client.luau) | `StarterPlayer.StarterPlayerScripts.NightLighting` | 1 |
| [RailroadEffects.client.luau](../src/RailroadEffects.client.luau) | `StarterPlayer.StarterPlayerScripts.RailroadEffects` | 1 |
| [RailroadSpawners.server.luau](../src/RailroadSpawners.server.luau) | `ServerScriptService.RailroadSpawners` | 1 |
| [RailroadTickets.server.luau](../src/RailroadTickets.server.luau) | `ServerScriptService.RailroadTickets` | 1 |
| [RankGUI.server.luau](../src/RankGUI.server.luau) | `Workspace.Running Scripts.RankGUI` | 1 |
| [RemainSeated.client.luau](../src/RemainSeated.client.luau) | `ServerStorage.RailroadStock.Hourly Coaches.squarian.Model.Control.RemainSeated` | 24 |
| [RemoteCab.client.luau](../src/stock/RemoteCab.client.luau) | `ServerScriptService.TrainRemote.Train Remote.RemoteCab` | 1 |
| [RouteFlags.client.luau](../src/RouteFlags.client.luau) | `StarterPlayer.StarterPlayerScripts.RouteFlags` | 1 |
| [SensorScript.server.luau](../src/SensorScript.server.luau) | `Workspace.Man Made Objects.Signal.SensorScript` | 1 |
| [SpawnerMenu.client.luau](../src/SpawnerMenu.client.luau) | `Workspace.Spawners.Paradise Freight Spawner.ClickDetector.Script.ScreenGui.LocalScript` | 4 |
| [Sprint.client.luau](../src/Sprint.client.luau) | `StarterPlayer.StarterPlayerScripts.Sprint` | 1 |
| [StockControls.luau](../src/StockControls.luau) | `ServerScriptService.StockControls` | 1 |
| [StockEngineer.luau](../src/StockEngineer.luau) | `ServerScriptService.StockEngineer` | 1 |
| [StockFactory.luau](../src/StockFactory.luau) | `ServerScriptService.StockFactory` | 1 |
| [StockKeys.client.luau](../src/StockKeys.client.luau) | `StarterPlayer.StarterPlayerScripts.StockKeys` | 1 |
| [StockPreview.luau](../src/StockPreview.luau) | `ServerScriptService.StockPreview` | 1 |
| [StockRetirement.luau](../src/StockRetirement.luau) | `ServerScriptService.StockRetirement` | 1 |
| [StockRig.luau](../src/StockRig.luau) | `ServerScriptService.StockRig` | 1 |
| [TrainRemote.server.luau](../src/TrainRemote.server.luau) | `ServerScriptService.TrainRemote` | 1 |
| [Travel.client.luau](../src/Travel.client.luau) | `StarterGui.Fast Travel Menu.Travel` | 1 |
| [TruckLights.server.luau](../src/TruckLights.server.luau) | `Workspace.Roads.Amish Truck.2018 Kenworth W900.Lights.HiBeams.Part.Lights.Script` | 29 |
| [TruckParking.server.luau](../src/TruckParking.server.luau) | `Workspace.Roads.Amish Truck.2018 Kenworth W900.Body.VehicleSeat.ATSGiver` | 1 |
| [TruckReverse.server.luau](../src/TruckReverse.server.luau) | `Workspace.Roads.Amish Truck.2018 Kenworth W900.Lights.Reverse.Part.Rev.Script` | 1 |
| [TruckSeat.server.luau](../src/TruckSeat.server.luau) | `Workspace.Roads.Amish Truck.2018 Kenworth W900.Body.VehicleSeat.SeatPermission` | 1 |
| [Whistle.client.luau](../src/stock/Whistle.client.luau) | `ServerStorage.RailroadStock.SRC 7312 Christmas Lights.SRC 7312.Locomotive.GUI Drive.Drive.StockWhistle.LocalScript` | 83 |
