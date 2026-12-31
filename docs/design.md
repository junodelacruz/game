# Design

## Combat direction

Sword combat should be fluid like Ghost of Tsushima: fast, and needing skill and timing. The reference is for feel
only; nothing from that game is copied or used.

- Every attack has a readable wind-up, then a very fast cut, then a short held pose that flows into the next move.
- Enemies fight back: they step into swings, vary their timing and react to being hit. You cannot just walk away.
- Skill comes from dodging, guarding and parrying. Input responds at once; responsiveness beats realistic animation.
- Player-versus-player fights are wanted eventually (see decisions.md, issue #113).

Study with measured timings: https://claude.ai/artifact/MScfBcYWiNd98qEYZRsw7P (private to its author). Its starting
values to playtest: enemy warning at least 0.4 s before the first hit, follow-ups 0.3 to 0.4 s apart, dodge
protection 0.2 to 0.25 s (only once the late-dodge wait, #124, is in), parry window about 0.2 s.
