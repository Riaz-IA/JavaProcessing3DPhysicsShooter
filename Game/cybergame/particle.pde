class Particle {
  PVector pos;
  PVector vel;
  int lifespan, maxLifespan;
  color col;
  float gravity = 0;
  float size = 3.0;

  // 1 Muzzle Flash / Sparks
  Particle(PVector startPos, PVector baseDir) {
    this.pos = startPos.copy();
    this.lifespan = 30;
    this.maxLifespan = 30;
    this.size = random(2, 4); 
    
    float r = random(100, 150);
    float g = random(220, 255); 
    float b = 255;             
    this.col = color(r, g, b);
    
    PVector randomVec = PVector.random3D();
    randomVec.mult(0.4);
    
    this.vel = PVector.add(baseDir, randomVec);
    this.vel.normalize();
    this.vel.mult(random(3, 8));
    
    this.gravity = 0.4; 
  }
  
  // 2 Thrusters / Trails 
  Particle(PVector startPos, PVector velocity, color pColor, int pLifespan) {
    this.pos = startPos.copy();
    this.vel = velocity.copy();
    this.lifespan = pLifespan;
    this.maxLifespan = pLifespan;
    this.size = random(3, 6);
    
    float r = red(pColor) + random(-20, 20);
    float g = green(pColor) + random(-20, 20);
    float b = blue(pColor) + random(-20, 20);
    this.col = color(constrain(r,0,255), constrain(g,0,255), constrain(b,0,255), alpha(pColor));
    this.gravity = 0;
  }

  // 3 Blood / Liquid 
  Particle(PVector startPos, PVector bulletVel, boolean isBlood) {
    this.pos = startPos.copy();
    this.lifespan = (int)random(40, 70);
    this.maxLifespan = this.lifespan;
    this.size = random(2.5, 6.0); 
    this.col = color(random(200, 255), 0, 0, 220);
    
    this.vel = PVector.random3D();
    this.vel.mult(random(1.0, 4.0)); 
    
    PVector impactDir = bulletVel.copy();
    impactDir.normalize(); 
    impactDir.mult(random(1.5, 3.5)); 
    
    this.vel.add(impactDir);
    this.gravity = 0.5; 
  }

  void update() {
    vel.y += gravity; 
    pos.add(vel);
    float groundHeight = getHeightAt(pos.x, pos.z);
    
    if (pos.y >= groundHeight) {
        pos.y = groundHeight;
        if (abs(vel.y) > 1.5) {
            vel.y *= -0.5; 
            vel.x *= 0.8;  
            vel.z *= 0.8;
        } else {
            vel.y = 0;
            vel.x *= 0.5;
            vel.z *= 0.5;
        }
    }
    if (size > 0.5) size *= 0.96;
    lifespan--;
  }

  boolean isDead() {
    return lifespan <= 0 || size < 0.2;
  }
}
