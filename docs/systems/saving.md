# Saving

Keeps a player's level, upgrades and quest state between visits (issue #182). Server only.

## Using it
`DataService.get(player)` in `src/server/Data` returns the player's record: `level`, `upgrades`, `quests`. Change the
table and it is saved. It is `nil` while loading, and stays `nil` when the load failed, so grant and spend nothing then.

## Rules
- One data store, one key per player: `User_<UserId>`, holding `{ data, session }`.
- `session` is a lock naming the server session that may write. A load waits up to about 30 s for another server's
  lock; a lock not renewed for 10 minutes (a crashed server) may be taken over.
- Saved on leave, on shutdown and every 2 minutes.
- A player whose load fails (store down, still locked, or a save that cannot be understood) plays with no record and
  nothing is written. The server output says why. They are not told in game.

## Changing the data
- New field: add it to `defaults` in `Config/PlayerData`; older saves get it on load.
- Renamed, moved or reinterpreted field: add a step to `PlayerRecord.migrations`, with a test.
- A save from a newer version than the server knows is left alone.

## Setup outside the code
- Studio playtests need Game Settings > Security > "Enable Studio Access to API Services". There is one place, so
  Studio then reads and writes the same data as the published game.
- For right-to-be-forgotten requests, add the template `User_{UserId}` (data store `PlayerData`, scope `global`) in
  Creator Hub > Data Stores Manager > RTBF Deletion (beta).
