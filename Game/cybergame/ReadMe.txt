My game is a wave based arena survival game. (all sprites are made by me, some sounds are from online)

YOU MUST INCLUDE SOUND LIBRARY PAPPLET <------ important

Click to shoot, use WASD for movement, and Space to jump. The game features advanced physics-based movement, allowing for CS/Valorant-style air-strafing and momentum control.

Defeating enemies will grant score, gain score to unlock new weapons that can be selected by pressing the numbers at the top of your keyboard.

Weapons
Weapons deal damage and apply physical knockback to enemies based on the mass of the bullets.
1 - pistol (Standard damage and knockback)
2 - shotgun (Close range, strong knockback)
3 - super shotgun (Massive burst damage, launches light enemies backward)
4 - burst rifle (Accurate, high knockback)
5 - minigun (High fire rate, very low knockback)

Physics Interactions
Momentum & Knockback: Enemies have different weights (mass). A heavy Tank will barely flinch when shot, while a light Shooter will be thrown backward by a shotgun blast.
Blood: Enemies drop blood when shot, standing in the blood spreads the pools.
Armour plate: Tank drops armour plating when shot (functionality not finalised)
Particle Physics: Sparks, blood splatters, and teleportation shards interact with the 3D terrain. They feature elasticity (bouncing off the floor) and friction (sliding to a halt).
Movement too.

Newtons Laws:
1st Law - Enemies dont just rage quit when shot, they bounce back, or with enough momentum they slide to a halt gradually because of damping.
2nd Law - Acceleration is inversely proportional to mass. When a Super Shotgun hits a light enemy (mass 25), the force results in massive acceleration, throwing them backward. When that exact same force hits the Tank (mass 80), the acceleration is tiny, and it barely flinches.
3rd Law - When a bullet collides with an enemy, it doesn't just subtract a health number. It physically acts upon the enemy, transferring its kinetic energy (bullet mass × velocity) into the enemy's momentum pool, creating a mathematically accurate knockback reaction.
Elasticity & Restitution: Particles (sparks/shards) use a Coefficient of Restitution (-0.5) to mathematically invert their vertical velocity and bounce when they collide with the procedural 3D floor geometry.

Environment - Very Important Read!!!
After 10 points, the player will gain a slowly regenerating overshield that acts as a buffer healthbar.
Pause by pressing P.
Noclip by pressing N, (while in noclip, e to move up, q to move down).
G to toggle the world grid.
There is randomly generated terrain, which you can climb up and navigate.
Enemies have a random chance of dropping a medkit as a small green circle that can heal the player if they walk into it.

Some enemies have unique mechanics and interactions
Standard enemy - Light mass. Rushes in to melee the player. Highly vulnerable to weapon knockback.
Enemy Shooter - Very light mass. Walks close to the player to shoot them, but will back away if walked towards. Has random chance to synchronise with other enemyshooters to overcharge and fly higher and shoot much faster.
Boss - Medium mass. Shares similar function to the enemy shooter. This enemy also has an overshield that regenerates if they have not taken damage in a short while (immune to knockback while shield is active). It also zaps the players shield when in close proximity.
Tank - Heavy mass. Large enemy with lots of health, almost completely immune to weapon knockback. Moves to melee the player but will bounce itself upon dealing damage.
Bloodmancer - Medium mass. Casts projectiles at the player from a distance, using blood from the ground.
Anti-Stuck Teleport - If any enemy gets trapped in the terrain or body-blocked for 4 seconds, they will trigger a "Dark Matter" recall. They emit a massive red shockwave and bouncing sparks, then instantly teleport to a valid location far away from the player.