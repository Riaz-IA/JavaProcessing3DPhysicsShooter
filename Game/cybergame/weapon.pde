class Weapon {
  int id;
  String name;
  float fireRate;
  boolean spread;
  float bulletSpeed;
  float bulletSize;
  int spreadAngle;
  
  int burstCount = 0;
  long burstStartTime = 0;
  boolean isBursting = false;
  SoundFile fireSound;

  Weapon(int id, String name, float fireRate, boolean spread, float bulletSpeed, float bulletSize, int spreadAngle, String soundFileName, PApplet applet) {
    this.id = id;
    this.name = name;
    this.fireRate = fireRate;
    this.spread = spread;
    this.bulletSpeed = bulletSpeed;
    this.bulletSize = bulletSize;
    this.spreadAngle = spreadAngle;
    this.fireSound = new SoundFile(applet, soundFileName);
  }

  void update(PVector playerPos, float playerYaw, float playerPitch) {
    if (isBursting) {
        long currentTime = millis();
        if (currentTime - burstStartTime >= 100) {
          if(burstCount < 3) {
            fireBullet(playerPos, playerYaw, playerPitch, playerPos.y - 40, 0); 
            burstCount++;
            burstStartTime = currentTime;
          } else {
            isBursting = false;
          }
        }
    }
  }

  void fire(PVector playerPos, float playerYaw, float playerPitch, float camY) {
    long currentTime = millis();
    if (currentTime - player.lastFireTime < fireRate) {
      return;
    }
    
    player.lastFireTime = currentTime;
    fireSound.play();
    fireSound.amp(0.2);

    if (name.equals("Burst Rifle")) {
        if (!isBursting) {
            isBursting = true;
            burstCount = 1;
            burstStartTime = currentTime;
            fireBullet(playerPos, playerYaw, playerPitch, camY, 0);
        }
        return;
    }
    
    int pellets = 1;
    if (name.equals("Shotgun")) pellets = 3;
    if (name.equals("Super Shotgun")) pellets = 8;

    for (int i = 0; i < pellets; i++) {
        float spreadX = 0;
        float spreadY = 0;
        if (spread || name.equals("Minigun")) {
            float currentSpread = name.equals("Minigun") ? spreadAngle * 0.4 : spreadAngle;
            spreadX = random(-0.1, 0.1) * (currentSpread / 10.0);
            spreadY = random(-0.1, 0.1) * (currentSpread / 10.0);
        }
        fireBullet(playerPos, playerYaw + spreadX, playerPitch + spreadY, camY, pellets);
    }
  }

  void fireBullet(PVector playerPos, float yaw, float pitch, float camY, int pellets) {
      float dirX = cos(yaw) * cos(pitch);
      float dirY = sin(pitch);
      float dirZ = sin(yaw) * cos(pitch);
      PVector direction = new PVector(dirX, -dirY, dirZ);
      
      float rightX = cos(yaw + HALF_PI);
      float rightZ = sin(yaw + HALF_PI);
      
      float damage = 20;
      float damageDecay = 0.0;
      float gravityDrop = 0.0;
      float bulletMass = 1.0;
      
      if (name.equals("Pistol")) {
          damage = 20; damageDecay = 0.05; gravityDrop = 0.02; 
          bulletMass = 2.5;
      } 
      else if (name.equals("Shotgun")) {
          damage = 25; damageDecay = 0.15; gravityDrop = 0.04; 
          bulletMass = 3.5;
      } 
      else if (name.equals("Super Shotgun")) {
          damage = 22.5; damageDecay = 0.4; gravityDrop = 0.07; 
          bulletMass = 6.0;
      } 
      else if (name.equals("Burst Rifle")) {
          damage = 17.5; damageDecay = 0.01; gravityDrop = 0.01; 
          bulletMass = 5.0;
      } 
      else if (name.equals("Minigun")) {
          damage = 12.5; damageDecay = 0.25; gravityDrop = 0.1; 
          bulletMass = 0.5;
      }
      
      PVector startPos = new PVector(playerPos.x, camY, playerPos.z);
      PVector forwardOffset = direction.copy(); forwardOffset.mult(45); 
      PVector sideOffset = new PVector(rightX, 0, rightZ); sideOffset.mult(10); 
      PVector downOffset = new PVector(0, 8, 0);
      startPos.add(forwardOffset).add(sideOffset).add(downOffset);
      bullets.add(new Bullet(startPos, direction, bulletSpeed, "player", bulletSize, damage, gravityDrop, damageDecay, bulletMass));
      createMuzzleFlash(startPos, direction);
  }
  
  void createMuzzleFlash(PVector startPos, PVector dir) {
    int particleCount = 3;
    if (name.equals("Shotgun")) particleCount = 8;
    if (name.equals("Super Shotgun")) particleCount = 12;
    if (name.equals("Minigun")) particleCount = 2;
    if (name.equals("Burst Rifle")) particleCount = 2;

    for (int i = 0; i < particleCount; i++) {
        globalParticles.add(new Particle(startPos, dir));
    }
  }
}
