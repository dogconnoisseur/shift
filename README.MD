CONTROL SHIFT

made for GitHub Game Off 2026, theme: SHIFT

shift control over a player and a monster

when controlling the player, the monster wants to kill you
when controlling the monster, the player runs away

switch between them to beat the level

entities move along a grid board
each input is one square move
have limitied number of switches
choose how you move and switch carefully to beat the level


player and monster are ai, the user can shift there attention either one of them to help the player kill the monster

fog of war and limited shifts

you control player movement

items, powerups and spells cards 

---

HOW IT PLAYS NOW

- you move the player, the monster chases. its next step is always shown (red mark)
- SHIFT spends a charge: for a few turns you steer the monster and the player runs on its own (blue mark)
- win: reach the exit, or walk the monster onto spikes
- lose: the monster reaches you, or you step on spikes

levels live in src/levels/ as ascii maps (. floor  # wall  ^ spikes  E exit  P player  M monster)
check every level is beatable with:  luajit tools/solve.lua

---

AI USE

i used Claude (Anthropic's AI assistant) as a coding assistant. it wrote a large part
of the code with me: the turn rules and AI, the level solver (tools/solve.lua), the
menus and tutorial, the sound effects (generated in code, src/audio.lua, not with AI
audio tools) and the build script (tools/build.sh). it also helped design some levels
and polish the UI.

i came up with the concept, made all the art, and directed and reviewed the work.
no AI-generated art.

---

LICENSE

- code (main.lua, conf.lua, src/, tools/): MIT, see LICENSE
- art and assets (shift-assets/): all rights reserved, see ASSETS-LICENSE.
  please don't reuse the art without asking.
- libraries in lib/ (hump, baton, a-star) keep their own licenses, stated at the top of each file
