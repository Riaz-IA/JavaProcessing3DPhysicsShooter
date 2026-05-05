class Boss extends Enemy {
  float shield = 100;
  float bulletSpeed = 10;
  PImage bossImg, shieldingImg;
  long lastBulletTime = 0;
  final int bulletInterval = 500;
  long lastDamageTime = 0;
  boolean regenerating = false;
  long lastLightningTime = 0;
  int lightningCooldown = 3000; // 3 seconds

  ArrayList<ShatteredPiece> shatteredPieces;
  ArrayList<PVector> path;
  int pathIndex = 0;
  long lastPathfindTime = 0;
  int pathTimer = 0;
  int pathDelay;

  Boss(float startX, float startY) {
    super(startX, startY);
    speed = 0.8;
    health = 250;
    healthnum = health;
    size = 80;
    enemyImg = loadImage("boss.png");
    shieldingImg = loadImage("shielding.png");
    shatteredPieces = new ArrayList<ShatteredPiece>();
    path = new ArrayList<PVector>();
    pathDelay = (int)random(30, 60); 
    pathTimer = (int)random(0, pathDelay);
    this.mass = 30;
  }

  @Override
  void update(float playerX, float playerZ, ArrayList<Enemy> enemies) {
    applyPhysics();
    
    if (millis() - lastLightningTime > lightningCooldown) {
       if (dist(x, y, playerX, playerZ) < 400) {
          fireLightning(new PVector(playerX, player.pos.y - 40, playerZ));
          lastLightningTime = millis();
       }
    }
    
    PVector playerPos = new PVector(playerX, 0, playerZ);
    PVector currentPos = new PVector(x, 0, y);
    float distanceToPlayer = PVector.dist(currentPos, playerPos);
    
    boolean hasLoS = hasLineOfSight(currentPos, playerPos);
    PVector desiredVel = new PVector(0,0,0);
    pathTimer--;
    if (hasLoS) {
      path.clear(); pathIndex = 0;
      if (distanceToPlayer > 300) { desiredVel = PVector.sub(playerPos, currentPos); } else if (distanceToPlayer < 200) { desiredVel = PVector.sub(currentPos, playerPos); }
      if (millis() - lastBulletTime >= bulletInterval) { fireBullet(player.pos); lastBulletTime = millis(); }
    } else {
      if (path.isEmpty() || pathTimer <= 0 || PVector.dist(playerPos, path.get(path.size()-1)) > TILE_SIZE * 3) {
        path = findPath(currentPos, playerPos); pathIndex = 0; pathTimer = pathDelay;
        if (!path.isEmpty() && PVector.dist(currentPos, path.get(0)) < TILE_SIZE * 0.5) pathIndex = 1; 
      }
      if (!path.isEmpty() && pathIndex < path.size()) {
        PVector targetNode = path.get(pathIndex);
        if (PVector.dist(currentPos, targetNode) < speed * 1.5) { pathIndex++; } else { desiredVel = PVector.sub(targetNode, currentPos); }
      }
    }
    if (desiredVel.mag() > 0) { desiredVel.normalize(); desiredVel.mult(speed); }
    float originalX = x; x += desiredVel.x; if (checkCollisionWithEnvironment(x, y)) { x = originalX; }
    float originalY = y; y += desiredVel.z; if (checkCollisionWithEnvironment(x, y)) { y = originalY; }
    if (millis() - lastDamageTime >= 2000 && !regenerating && shield < 125) regenerating = true;
    
    if (regenerating) {
      shield += 0.5;
      if (shield >= 125) {
        shield = 125;
        regenerating = false;
      }
    }
    
    for (int i = shatteredPieces.size() - 1; i >= 0; i--) {
        ShatteredPiece sp = shatteredPieces.get(i);
        sp.update();
        if (sp.isDead()) shatteredPieces.remove(i);
    }
  }
  
  void fireLightning(PVector target) {
      PVector start = new PVector(x, y_pos - size*2, y);
      if (player.shield > 0) {
         player.shield = 0;
         player.shieldTimer = -500;
         player.setUnlockMessage("SHIELDS EMP'D!");
      } else {
         player.takeDamage(20);
      }
      int segments = 10;
      PVector curr = start.copy();
      PVector step = PVector.sub(target, start);
      step.div(segments);
      
      for(int i=0; i<segments; i++) {
         PVector next = PVector.add(curr, step);
         next.x += random(-20, 20);
         next.y += random(-20, 20);
         next.z += random(-20, 20);
         globalParticles.add(new Particle(curr, PVector.sub(next, curr), color(100, 200, 255), 5000));
         curr = next;
      }
  }
  
  @Override
  void displaySprite() {
    super.displaySprite();
    if (regenerating && frameCount % 20 < 10) drawEffect3D(shieldingImg);
    
    hint(DISABLE_DEPTH_MASK);
    for (ShatteredPiece sp : shatteredPieces) sp.display3D();
    hint(ENABLE_DEPTH_MASK);
  }
  

  void drawEffect3D(PImage img) { pushMatrix(); translate(x, y_pos - size * 2 - 25, y); float angleToPlayer = atan2(player.pos.z - y, player.pos.x - x); rotateY(-angleToPlayer + HALF_PI); beginShape(QUADS); texture(img); float effectSize = 32; vertex(-effectSize/2, -effectSize, 0, 0, 0); vertex(effectSize/2, -effectSize, 0, img.width, 0); vertex(effectSize/2, 0, 0, img.width, img.height); vertex(-effectSize/2, 0, 0, 0, img.height); endShape(); popMatrix(); }
  void drawHealthBar3D() { pushMatrix(); translate(x, y_pos - size * 2.5, y); float angleToPlayer = atan2(player.pos.z - y, player.pos.x - x); rotateY(-angleToPlayer + HALF_PI); float boxW = 100; float boxH = 10; float gap = 2; noStroke(); float hpPct = constrain((float)health / (float)healthnum, 0, 1); float hpInnerW = (boxW - 4) * hpPct; float hpShift = (hpInnerW - (boxW - 4)) / 2.0; pushMatrix(); translate(hpShift, 0, 0); color hpColor = lerpColor(color(255, 0, 0), color(0, 255, 0), hpPct); fill(hpColor); emissive(hpColor); box(hpInnerW, boxH - 4, 6); emissive(0,0,0); popMatrix(); hint(DISABLE_DEPTH_MASK); fill(0, 255, 255, 40); box(boxW, boxH, 10); hint(ENABLE_DEPTH_MASK); if (shield > 0) { pushMatrix(); translate(0, -boxH - gap, 0); float shPct = constrain(shield / 125.0, 0, 1); float shInnerW = (boxW - 4) * shPct; float shShift = (shInnerW - (boxW - 4)) / 2.0; pushMatrix(); translate(shShift, 0, 0); fill(0, 100, 255); emissive(0, 100, 255); box(shInnerW, boxH - 4, 6); emissive(0,0,0); popMatrix(); hint(DISABLE_DEPTH_MASK); fill(0, 100, 255, 40); box(boxW, boxH, 10); hint(ENABLE_DEPTH_MASK); popMatrix(); } popMatrix(); }
  void fireBullet(PVector playerPos) { PVector startPos = new PVector(this.x, this.y_pos - this.size, this.y); PVector targetPos = playerPos.copy(); targetPos.y -= 40; PVector dir = PVector.sub(targetPos, startPos); dir.normalize(); enemyBullets.add(new Bullet(startPos, dir, bulletSpeed, "enemy", 12, 10, 0, 0, 2.0)); createMuzzleFlash(startPos, dir); }
  void createMuzzleFlash(PVector startPos, PVector dir) { for (int i = 0; i < 20; i++) globalParticles.add(new Particle(startPos, dir)); }

  @Override
  boolean checkBulletCollision(Bullet b) {
    if (dist(x, y, b.pos.x, b.pos.z) < size) {
      lastDamageTime = millis();
      regenerating = false; 
      if (shield > 0) {
        shield -= b.currentDamage;
        createShatterEffect();
      } else {
        health -= b.currentDamage;
        float impactForceX = b.vel.x * (b.mass / this.mass);
        float impactForceZ = b.vel.z * (b.mass / this.mass);
        this.knockback.x += impactForceX;
        this.knockback.y += impactForceZ;
      }
      return true;
    }
    return false;
  }

  void createShatterEffect() {
    PVector center = new PVector(x, y_pos - size * 1.5, y);
    for (int i = 0; i < 12; i++) shatteredPieces.add(new ShatteredPiece(center, "SHARD"));
    for (int i = 0; i < 20; i++) shatteredPieces.add(new ShatteredPiece(center, "SPARK"));
    shatteredPieces.add(new ShatteredPiece(center, "WAVE"));
  }
}
