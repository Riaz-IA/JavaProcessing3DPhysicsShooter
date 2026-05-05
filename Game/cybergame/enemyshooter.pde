class EnemyShooter extends Enemy {
  float maxGunX = -55.0; float maxGunY = 60.0; float maxGunZ = 60.0;
  float maxHealthZ = 90.0; 
  float modelScale = 2.0; 
  PShape model;
  float bulletSpeed = 15;
  long lastBulletTime = 0;
  int bulletInterval = 1000;
  long lastPathfindTime = 0;
  boolean overdrive = false;
  long overdriveStartTime = 0;
  long overdriveCooldownStart = 0;
  final int OVERDRIVE_DURATION = 5000;
  final int OVERDRIVE_COOLDOWN = 12000; 

  EnemyShooter(float startX, float startY, PShape objModel) {
    super(startX, startY);
    speed = 1.2; 
    health = 100; 
    healthnum = health; 
    size = 40; 
    path = new ArrayList<PVector>();
    this.model = objModel;
    
    overdriveCooldownStart = millis() + (int)random(0, 5000); 
    shooterHive.add(this);
  }
  
  void removeFromHive() {
     shooterHive.remove(this);
  }

  void triggerHiveOverdrive() {
    long now = millis();
    for (EnemyShooter es : shooterHive) {
      if (!es.overdrive) {
        es.overdrive = true;
        es.overdriveStartTime = now;
        es.bulletInterval = 250; 
        es.overdriveCooldownStart = now; 
      }
    }
  }

  @Override
  void applyPhysics() {
    float hoverHeight = -150; 
    if (overdrive) hoverHeight = -300; 
    float bob = sin(millis() * 0.002) * 20; 
    y_pos = lerp(y_pos, hoverHeight + bob, 0.05);
  }

  @Override
  void update(float playerX, float playerZ, ArrayList<Enemy> enemies) {
    if (health <= 0) { removeFromHive(); return; }
    applyPhysics();
    long currentTime = millis();
    
    if (!overdrive) {
      if (currentTime - overdriveCooldownStart > OVERDRIVE_COOLDOWN) triggerHiveOverdrive(); 
    } else {
      globalParticles.add(new Particle(new PVector(x, y_pos+10, y), new PVector(0,1,0), color(255, 100, 0), 10));
      if (currentTime - overdriveStartTime > OVERDRIVE_DURATION) {
         overdrive = false; overdriveCooldownStart = currentTime; bulletInterval = 1000; 
      }
    }

    PVector thrusterPos = new PVector(x, y_pos + 10, y); 
    PVector thrusterVel = new PVector(random(-1, 1), random(2, 4), random(-1, 1)); 
    color thrusterColor = overdrive ? color(255, 50, 0, 200) : color(60, 180, 255, 200); 
    globalParticles.add(new Particle(thrusterPos, thrusterVel, thrusterColor, 25));
    
    PVector currentPos = new PVector(x, 0, y);
    PVector playerPos = new PVector(playerX, 0, playerZ);
    float distanceToPlayer = PVector.dist(currentPos, playerPos);
    boolean hasLoS = checkLineOfSight3D(x, y_pos - size, y, player.pos.x, player.pos.y - 40, player.pos.z);
    PVector desiredVel = new PVector(0,0,0);
    
    if (hasLoS) {
      if (distanceToPlayer > 800) { 
        desiredVel = PVector.sub(playerPos, currentPos); 
      } else if (distanceToPlayer < 500) { 
        desiredVel = PVector.sub(currentPos, playerPos); 
      }
      if (currentTime - lastBulletTime >= bulletInterval) { 
        fireBullet(player.pos); lastBulletTime = currentTime; 
      }
    } else {
      desiredVel = PVector.sub(playerPos, currentPos); 
    }

    float strafeSpeed = speed * 0.6;
    desiredVel.x += cos(currentTime * 0.001 + (x * 0.1)) * strafeSpeed;
    desiredVel.z += sin(currentTime * 0.001 + (y * 0.1)) * strafeSpeed;

    if (desiredVel.magSq() > 0) { desiredVel.normalize(); desiredVel.mult(speed); }
    
    float originalX = x; x += desiredVel.x; if (checkWallCollisionOnly(x, y)) x = originalX;
    float originalY = y; y += desiredVel.z; if (checkWallCollisionOnly(x, y)) y = originalY;
  }
  
  @Override
  void displaySprite() {
    pushMatrix();
    translate(x, y_pos - size, y);
    float angleToPlayer = atan2(player.pos.x - x, player.pos.z - y);
    rotateY(angleToPlayer + PI);
    rotateZ(PI);
    scale(-modelScale, modelScale, modelScale); 
    
    if (overdrive) {
       tint(255, 100, 100); 
    } else {
       noTint(); 
    }
    
    shape(model);
    noTint(); 
    popMatrix();
  }
  @Override
  boolean checkBulletCollision(Bullet b) {
    if (b.pos.y < y_pos && b.pos.y > y_pos - size * 4) {
       if (dist(x, y, b.pos.x, b.pos.z) < size) {
         this.health -= b.currentDamage;
         createBloodEffect(b.pos, b.vel);
         
         float impactForceX = b.vel.x * (b.mass / this.mass);
         float impactForceZ = b.vel.z * (b.mass / this.mass);
         this.knockback.x += impactForceX;
         this.knockback.y += impactForceZ;
         
         return true;
       }
    }
    return false;
  }

  @Override
  void drawHealthBar3D() {
      pushMatrix();
      float hbHeight = (maxHealthZ * modelScale) + 30; 
      translate(x, y_pos - size - hbHeight, y); 
      float angleToPlayer = atan2(player.pos.z - this.y, player.pos.x - this.x);
      rotateY(-angleToPlayer + HALF_PI);
      noStroke();
      float hpPct = constrain((float)health / (float)healthnum, 0, 1);
      float boxW = 50; float boxH = 8;
      float innerW = (boxW - 4) * hpPct; 
      float shift = (innerW - (boxW - 4)) / 2.0;
      pushMatrix();
      translate(shift, 0, 0);
      color healthColor = lerpColor(color(255, 0, 0), color(0, 255, 0), hpPct);
      fill(healthColor); emissive(healthColor); box(innerW, boxH - 4, 6); emissive(0,0,0);
      popMatrix();
      hint(DISABLE_DEPTH_MASK);
      fill(0, 255, 255, 50); box(boxW, boxH, 10);
      hint(ENABLE_DEPTH_MASK);
      popMatrix();
  }
  
  boolean checkWallCollisionOnly(float tx, float ty) { float halfSize = size / 2; for (Wall w : walls) { float halfWall = w.size / 2; if (tx + halfSize > w.pos.x - halfWall && tx - halfSize < w.pos.x + halfWall && ty + halfSize > w.pos.z - halfWall && ty - halfSize < w.pos.z + halfWall) { return true; } } return false; }
  boolean checkLineOfSight3D(float x1, float y1, float z1, float x2, float y2, float z2) { 
    PVector start = new PVector(x1, y1, z1); 
    PVector end = new PVector(x2, y2, z2); 
    PVector dir = PVector.sub(end, start); 
    float dist = dir.mag(); 
    dir.normalize(); 
    for (float i = 0; i < dist; i += 20) { 
      PVector p = PVector.add(start, PVector.mult(dir, i)); 
      for (Wall w : walls) { 
        if (p.x > w.pos.x - w.size/2 && p.x < w.pos.x + w.size/2 && p.z > w.pos.z - w.size/2 && p.z < w.pos.z + w.size/2) return false; 
      } 
      if (p.y > -65) { 
        for (Pillar pillar : pillars) { 
          if (p.x > pillar.pos.x - pillar.size/2 && p.x < pillar.pos.x + pillar.size/2 && p.z > pillar.pos.z - pillar.size/2 && p.z < pillar.pos.z + pillar.size/2) return false; 
        } 
      } 
    } 
    return true; 
  }
  void fireBullet(PVector playerPos) { float angle = atan2(player.pos.x - x, player.pos.z - y) + PI; float rightX = cos(angle); float rightZ = -sin(angle); float fwdX = sin(angle); float fwdZ = cos(angle); float scaledGunX = -maxGunX * modelScale; float scaledGunY = maxGunY * modelScale; float scaledGunZ = maxGunZ * modelScale; float spawnX = x + (rightX * scaledGunX) + (fwdX * scaledGunY); float spawnY = (y_pos - size) - scaledGunZ; float spawnZ = y + (rightZ * scaledGunX) + (fwdZ * scaledGunY); PVector startPos = new PVector(spawnX, spawnY, spawnZ); PVector targetPos = playerPos.copy(); targetPos.y -= 40; PVector dir = PVector.sub(targetPos, startPos); dir.x += random(-0.05, 0.05); dir.z += random(-0.05, 0.05); dir.normalize(); enemyBullets.add(new Bullet(startPos, dir, bulletSpeed, "enemy", 9, 7, 0, 0, 1.0)); for(int i=0; i<10; i++) globalParticles.add(new Particle(startPos, dir)); }
  @Override void checkAttack(Player p) {}
}
