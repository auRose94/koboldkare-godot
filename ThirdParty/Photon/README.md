# Deprecated Photon Compatibility Layer

This directory contains translated Unity/Photon API shapes preserved for
migration and source-reference work. It is not a supported runtime framework.

Use Godot-native `MultiplayerAPI`, `MultiplayerSpawner`,
`MultiplayerSynchronizer`, and `@rpc` for new code. Remove scene references to
these scripts as each prefab or map is migrated; delete this directory only
after the active scene dependency audit is empty.
