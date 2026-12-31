# Decisions

1. **Realistic, not ink or comic.** The art-directions page recommended ink or comic, but the later *made realistic* artifact and the brief both choose realism. Its listed risks become requirements P1 to P4.
2. **Godot 4.7.2 and GDScript.** Open source, scripted end to end, exports Windows, Linux and macOS from CI, no licence conflict with a public repository.
3. **Generated assets.** Models, textures and sound come from scripts in `tools/` (Blender as a Python module, NumPy). That keeps every asset original, reproducible and free of unclear licences.
4. **People start from the MakeHuman/MPFB base mesh (CC0)** and are shaped, dressed and textured here. Body motion starts from the CMU motion capture database, which allows use in released products, retargeted and edited; climbing and cloth moves are authored.
5. **One connected city, always loaded.** Four dense quarters of about 90 m each around one square, so the view from a roof is the real level, not a backdrop.
6. **Mission routes are data that a bot can run.** Solvability is then a test in real physics, not an opinion.
7. **Sprint is "run held".** Gentle stick walks, full stick jogs, run held sprints; that maps the three drain rates onto two inputs.
8. **The name stays *Turncoat*.** It is an ordinary word and says what the game is about. A search of stores and game lists (30 December 2026) found *Turncoat Chronicle*, a strategy game on Steam, and several small games called *Turncoat* or *Turncoat* with a second word, none of them a parkour or colour game. That was a web search, not a trademark search: before the game is ever sold, somebody should make one. The search found no game that uses Selvedge or Chancellor Mordant.
