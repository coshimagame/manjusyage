# Stage 04: cloud corridor (scenery only)

New native pixel layers, composited at 2× nearest filtering. Reference (not sampled): the Stage 4 row of the user-supplied eight-stage concept board and STAGE_BACKGROUND_CONCEPTS_V01.md. Source: `tools/draw_sky_corridor.py`; regenerate from the repository root with Pillow installed.

| RGBA layer | Native size | Pivot (x,y from top-left) | Use |
| --- | --- | --- | --- |
| far | 400×176 | 0,0 | seamless far horizon |
| near | 400×176 | 0,0 | seamless near horizon |
| bridge | 228×93 | 0,0 | repeating floating viaduct |

Scenery has no collision. The regular terrain outlines and organs remain in front; stage rules are unchanged.
