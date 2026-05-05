class Enemy {
  float x, y;
  float y_pos = 0; float y_velocity = 0;
  float speed = 2;
  int health = 50, healthnum = 50;
  float size = 50;
  PImage enemyImg;
  boolean isVisible = true;
  ArrayList<PVector> path;
  int pathIndex = 0;
  int pathTimer = 0; int pathDelay;

  long lastAttackTime = 0;
  int attackCooldown = 1500; 
  boolean isAttacking = false;
  float swingAngle = 0;
  float attackRange = 70;
  int damage = 15;
  String weaponName = "Machete";
  float windUpAngle = 0; 
  
  // Anti-stuck System
  PVector lastSavedPos;
  long lastPosSaveTime = 0;
  int stuckSeconds = 0;
  ArrayList<DarkMatterFX> darkMatterEffects;
  float mass = 20.0;
  PVector knockback = new PVector(0, 0);

  Enemy(float startX, float startY) {
    this.x = startX; this.y = startY;
    speed = random(1.5, 2.25);
    enemyImg = loadImage("bad_guy_amalgam.png");
    path = new ArrayList<PVector>();
    pathDelay = (int)random(15, 30); pathTimer = (int)random(0, pathDelay);
    
    lastSavedPos = new PVector(x, y);
    lastPosSaveTime = millis();
    darkMatterEffects = new ArrayList<DarkMatterFX>();
  }
  
  void checkAttack(Player p) {
    float d = dist(x, y, p.pos.x, p.pos.z);
    if (d < attackRange + 120 && !isAttacking) { windUpAngle = lerp(windUpAngle, PI * 0.75, 0.1); } 
    else if (!isAttacking) { windUpAngle = lerp(windUpAngle, 0, 0.1); }

    if (isAttacking) {
      swingAngle += 0.4; 
      if (swingAngle > PI + windUpAngle) { 
        isAttacking = false; swingAngle = 0; windUpAngle = 0; 
        if (d < attackRange) p.takeDamage(damage);
      }
    } 
    else if (d < attackRange && millis() - lastAttackTime > attackCooldown) {
      isAttacking = true; lastAttackTime = millis(); swingAngle = 0;
    }
  }

  void update(float playerX, float playerZ, ArrayList<Enemy> others) {
    long currentTime = millis();
    if (currentTime - lastPosSaveTime > 1000) { 
       float distMoved = dist(x, y, lastSavedPos.x, lastSavedPos.y);
       if (distMoved < 30) stuckSeconds++; else stuckSeconds = 0; 
       lastSavedPos.set(x, y); lastPosSaveTime = currentTime;
       if (stuckSeconds >= 4) { performDarkMatterRecall(); return; }
    }
    
    if (isAttacking) { applyPhysics(); return; } 
    
    applyPhysics();
    PVector playerPos = new PVector(playerX, 0, playerZ);
    PVector currentPos = new PVector(x, 0, y);
    float distanceToPlayer = PVector.dist(currentPos, playerPos);
    PVector desiredVel = new PVector();
    pathTimer--;
    
    if (distanceToPlayer < TILE_SIZE * 4 && hasLineOfSight(currentPos, playerPos)) {
      desiredVel = PVector.sub(playerPos, currentPos); 
      path.clear();
    } else {
      if (path.isEmpty() || pathTimer <= 0) { 
          path = findPath(currentPos, playerPos); pathIndex = 0; pathTimer = pathDelay; 
          if (!path.isEmpty() && PVector.dist(currentPos, path.get(0)) < TILE_SIZE * 0.5) pathIndex = 1; 
      }
      if (!path.isEmpty() && pathIndex < path.size()) {
        if (pathIndex < path.size() - 1) { 
            PVector nextNode = path.get(pathIndex + 1); 
            if (hasLineOfSight(currentPos, nextNode)) pathIndex++; 
        }
        PVector targetNode = path.get(pathIndex); 
        desiredVel = PVector.sub(targetNode, currentPos); 
        if (PVector.dist(currentPos, targetNode) < TILE_SIZE * 0.8) pathIndex++;
      }
    }
    
    PVector separationForce = separation(others); 
    separationForce.mult(2.5); 
    desiredVel.add(separationForce);
    
    if (desiredVel.magSq() > 0) { desiredVel.normalize(); desiredVel.mult(speed); }
    float moveX = desiredVel.x + knockback.x;
    float moveZ = desiredVel.z + knockback.y;
    float originalX = x; x += moveX; 
    if (checkCollisionWithEnvironment(x, y)) { 
        x = originalX; 
        knockback.x = 0;
    }
    
    float originalY = y; y += moveZ; 
    if (checkCollisionWithEnvironment(x, y)) { 
        y = originalY; 
        knockback.y = 0;
    }
    knockback.mult(0.85); 
  }

  void performDarkMatterRecall() {
     createDarkMatterEffect(x, y_pos - size * 1.5, y);
     float worldOffsetX = (levelWidth / 2.0) * TILE_SIZE; float worldOffsetZ = (levelHeight / 2.0) * TILE_SIZE;
     int spawnX, spawnZ; float newX = 0, newY = 0; int attempts = 0;
     do {
       spawnX = (int)random(1, levelWidth-1); spawnZ = (int)random(1, levelHeight-1);
       newX = spawnX * TILE_SIZE + TILE_SIZE / 2 - worldOffsetX; newY = spawnZ * TILE_SIZE + TILE_SIZE / 2 - worldOffsetZ;
       attempts++;
     } while ((!levelGrid[spawnX][spawnZ] || dist(newX, newY, player.pos.x, player.pos.z) < 1000) && attempts < 100);
     this.x = newX; this.y = newY; this.y_pos = getHeightAt(x, y); this.y_velocity = 0;
     this.path.clear(); this.stuckSeconds = 0; this.lastSavedPos.set(x, y);
     createDarkMatterEffect(x, y_pos - size * 1.5, y);
  }

  void createDarkMatterEffect(float effectX, float effectY, float effectZ) {
    PVector center = new PVector(effectX, effectY, effectZ);
    for (int i = 0; i < 12; i++) darkMatterEffects.add(new DarkMatterFX(center, "SHARD"));
    for (int i = 0; i < 20; i++) darkMatterEffects.add(new DarkMatterFX(center, "SPARK"));
    darkMatterEffects.add(new DarkMatterFX(center, "WAVE"));
  }

  void applyPhysics() { y_velocity += 0.8; y_pos += y_velocity; float groundHeight = getHeightAt(x, y); if (y_pos > groundHeight) { y_pos = groundHeight; y_velocity = 0; } }
  boolean checkCollisionWithEnvironment(float tx, float ty) { float halfSize = size / 2; for (Wall w : walls) { float halfWall = w.size / 2; if (tx + halfSize > w.pos.x - halfWall && tx - halfSize < w.pos.x + halfWall && ty + halfSize > w.pos.z - halfWall && ty - halfSize < w.pos.z + halfWall) return true; } boolean onStair = false; for(Stair s : stairs) { if (s.getHeightAt(tx, ty) > -9999) { onStair = true; break; } } if (onStair) return false; float pillarTop = -60; float collisionMargin = 5; for (Pillar pillar : pillars) { float halfPillar = pillar.size / 2 - collisionMargin; if (tx + halfSize > pillar.pos.x - halfPillar && tx - halfSize < pillar.pos.x + halfPillar && ty + halfSize > pillar.pos.z - halfPillar && ty - halfSize < pillar.pos.z + halfPillar) { if (y_pos <= pillarTop + 25) return false; return true; } } return false; }
  PVector separation(ArrayList<Enemy> others) { PVector steer = new PVector(0, 0); int count = 0; float desiredSeparation = size * 1.5; for (Enemy other : others) { if (other == this) continue; float d = dist(x, y, other.x, other.y); if ((d > 0) && (d < desiredSeparation)) { PVector diff = new PVector(x - other.x, y - other.y); diff.normalize(); diff.div(d); steer.add(diff); count++; } } if (count > 0) steer.div((float)count); if (steer.mag() > 0) { steer.normalize(); steer.mult(speed); } return steer; }
  boolean isCollidingWithPillar(Pillar pillar) { float halfPillar = pillar.size / 2; float halfEnemy = size / 2; return (x + halfEnemy > pillar.pos.x - halfPillar && x - halfEnemy < pillar.pos.x + halfPillar && y + halfEnemy > pillar.pos.z - halfPillar && y - halfEnemy < pillar.pos.z + halfPillar); }
  void drawHealthBar3D() { pushMatrix(); translate(x, y_pos - size * 2.5, y); float angleToPlayer = atan2(player.pos.z - this.y, player.pos.x - this.x); rotateY(-angleToPlayer + HALF_PI); noStroke(); float hpPct = constrain((float)health / (float)healthnum, 0, 1); float boxW = 50; float boxH = 8; float innerW = (boxW - 4) * hpPct; float shift = (innerW - (boxW - 4)) / 2.0; pushMatrix(); translate(shift, 0, 0); color healthColor = lerpColor(color(255, 0, 0), color(0, 255, 0), hpPct); fill(healthColor); emissive(healthColor); box(innerW, boxH - 4, 6); emissive(0,0,0); popMatrix(); hint(DISABLE_DEPTH_MASK); fill(0, 255, 255, 50); box(boxW, boxH, 10); hint(ENABLE_DEPTH_MASK); popMatrix(); }
  boolean checkCollision(float playerX, float playerZ, float playerSize) { return dist(x, y, playerX, playerZ) < (size / 2 + playerSize / 2); }
  
  boolean checkBulletCollision(Bullet b) { 
      float enemyBodyCenterY = y_pos - size; 
      float d = dist(x, enemyBodyCenterY, y, b.pos.x, b.pos.y, b.pos.z); 
      if (d < size && b.pos.y > y_pos - size * 2 && b.pos.y < y_pos) { 
          this.health -= b.currentDamage; 
          createSimBlood(b.pos, b.vel); 
          float impactForceX = b.vel.x * (b.mass / this.mass);
          float impactForceZ = b.vel.z * (b.mass / this.mass);
          this.knockback.x += impactForceX;
          this.knockback.y += impactForceZ;
          
          return true; 
      } 
      return false; 
  }
  
  void createBloodEffect(PVector hitPos, PVector bulletVel) { int count = (int)random(5, 8); for (int i = 0; i < count; i++) { globalParticles.add(new Particle(hitPos, bulletVel, true)); } }
  void createSimBlood(PVector hitPos, PVector bulletVel) { int count = (int)random(4, 7); for (int i = 0; i < count; i++) { PVector spread = PVector.random3D(); spread.mult(2.0); PVector impact = bulletVel.copy(); impact.normalize(); impact.mult(random(2, 5)); PVector finalVel = PVector.add(spread, impact); particleList.add(new SimParticle(hitPos, finalVel, false)); } }
  
  void displaySprite() {
    if (!isVisible) return;
    pushMatrix();
    translate(x, y_pos + 5, y); 
    float angleToPlayer = atan2(player.pos.z - this.y, player.pos.x - this.x);
    rotateY(-angleToPlayer + HALF_PI);
    
    noStroke();
    beginShape(QUADS);
    texture(enemyImg);
    vertex(-size, -size * 2, 0, 0, 0);
    vertex(size, -size * 2, 0, enemyImg.width, 0);
    vertex(size, 0, 0, enemyImg.width, enemyImg.height);
    vertex(-size, 0, 0, 0, enemyImg.height);
    endShape();
    
    pushMatrix();
    translate(25, -size, 10); 
    float totalAngle = -windUpAngle + swingAngle;
    rotateX(totalAngle);
    resetShader(); 
    noTexture();
    
    fill(100); box(5, 5, 30); translate(0, 0, 25); fill(200); emissive(50);
    if (weaponName.equals("Claymore")) box(5, 10, 80); else box(2, 5, 50); 
    emissive(0); popMatrix();
    popMatrix();
    shader(alphaTestShader); 
    
    hint(DISABLE_DEPTH_MASK);
    for (int i = darkMatterEffects.size() - 1; i >= 0; i--) {
        DarkMatterFX fx = darkMatterEffects.get(i); fx.update(); fx.display3D();
        if (fx.isDead()) darkMatterEffects.remove(i);
    }
    hint(ENABLE_DEPTH_MASK);
  }
}

class DarkMatterFX {
  PVector pos, vel, rotAxis; float rotAngle = 0, rotSpeed = 0, scale; int lifespan, maxLifespan; String type;
  DarkMatterFX(PVector startPos, String type) {
    this.pos = startPos.copy(); this.type = type;
    if (type.equals("SHARD")) { this.vel = PVector.random3D(); this.vel.mult(random(3, 8)); this.lifespan = 60; this.scale = random(15, 25); this.rotAxis = PVector.random3D(); this.rotSpeed = random(0.1, 0.3); } 
    else if (type.equals("SPARK")) { this.vel = PVector.random3D(); this.vel.mult(random(5, 12)); this.lifespan = 30; this.scale = random(2, 5); } 
    else if (type.equals("WAVE")) { this.vel = new PVector(0,0,0); this.lifespan = 25; this.scale = 10; }
    this.maxLifespan = this.lifespan;
  }
  void update() {
    if (type.equals("SHARD")) {
      vel.y += 0.8; 
      pos.add(vel);
      rotAngle += rotSpeed;
      float groundHeight = getHeightAt(pos.x, pos.z);
      if (pos.y >= groundHeight) {
          pos.y = groundHeight;
          
          if (abs(vel.y) > 2.0) {
              vel.y *= -0.6; 
              vel.x *= 0.7;  
              vel.z *= 0.7;
          } else {
              vel.y = 0; 
              vel.x *= 0.5; 
              vel.z *= 0.5;
          }
      }
    } 
    else if (type.equals("SPARK")) { 
      pos.add(vel); 
      vel.mult(0.9); 
    } 
    else if (type.equals("WAVE")) { 
      scale += 40; 
    }
    lifespan--;
  }
  boolean isDead() { return lifespan <= 0; }
  void display3D() {
    float alpha = map(lifespan, 0, maxLifespan, 0, 255);
    pushMatrix(); translate(pos.x, pos.y, pos.z); resetShader(); noTexture(); 
    if (type.equals("SHARD")) { rotate(rotAngle, rotAxis.x, rotAxis.y, rotAxis.z); noStroke(); fill(180, 0, 0, alpha); emissive(180, 0, 0); beginShape(TRIANGLES); vertex(-scale/2, -scale/2, 0); vertex( scale/2, -scale/2, 0); vertex( 0, scale/2, 0); endShape(); emissive(0,0,0); } 
    else if (type.equals("SPARK")) { stroke(255, 50, 50, alpha); strokeWeight(scale); point(0,0,0); noStroke(); } 
    else if (type.equals("WAVE")) { float angleToPlayer = atan2(player.pos.z - pos.z, player.pos.x - pos.x); rotateY(-angleToPlayer + HALF_PI); noFill(); stroke(200, 0, 0, alpha); strokeWeight(15); ellipse(0, 0, scale, scale); noStroke(); }
    popMatrix(); shader(alphaTestShader); 
  }
}
