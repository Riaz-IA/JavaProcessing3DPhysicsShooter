class Tank extends Enemy {
  
  Tank(float startX, float startY) {
    super(startX, startY);
    health = 200;
    healthnum = health;
    speed = random(0.5, 1.0);
    size = 80;
    enemyImg = loadImage("bad_guy_tank.png");
    this.mass = 80;
    this.damage = 35; 
    this.weaponName = "Claymore";
    this.attackRange = 100;
    this.attackCooldown = 2500;
  }

  @Override
  boolean checkCollision(float playerX, float playerZ, float playerSize) {
    float d = dist(x, y, playerX, playerZ);
    if (d < size/2 + playerSize/2) {
      player.takeDamage(health / 8.0);
      health -= health / 10.0;
      
      float angle = atan2(y - playerZ, x - playerX);
      player.pos.x -= cos(angle) * 15;
      player.pos.z -= sin(angle) * 15;
      return true;
    }
    return false;
  }

  @Override
  boolean checkBulletCollision(Bullet b) {
    if (dist(x, y, b.pos.x, b.pos.z) < size) {
      this.health -= b.currentDamage * 0.7; // 30% Damage resistance
      createArmorEffect(b.pos, b.vel);
      float impactForceX = b.vel.x * (b.mass / this.mass);
      float impactForceZ = b.vel.z * (b.mass / this.mass);
      this.knockback.x += impactForceX;
      this.knockback.y += impactForceZ;
      
      return true;
    }
    return false;
  }
  
  void createArmorEffect(PVector hitPos, PVector bulletVel) {
    int count = (int)random(3, 6);
    for (int i = 0; i < count; i++) {
       PVector spread = PVector.random3D();
       spread.mult(4.0);
       PVector impact = bulletVel.copy();
       impact.normalize();
       impact.mult(random(2, 6)); 
       
       PVector finalVel = PVector.add(spread, impact);
       particleList.add(new SimParticle(hitPos, finalVel, true));
    }
  }
  
}
