class ShatteredPiece {
  PVector pos, vel, rotAxis;
  float rotAngle = 0, rotSpeed = 0;
  int lifespan, maxLifespan;
  String type;
  float scale;
  
  ShatteredPiece(PVector startPos, String type) {
    this.pos = startPos.copy();
    this.type = type;
    if (type.equals("SHARD")) {
      this.vel = PVector.random3D();
      this.vel.mult(random(3, 8));
      this.lifespan = 60;
      this.scale = random(15, 25);
      this.rotAxis = PVector.random3D();
      this.rotSpeed = random(0.1, 0.3);
    } else if (type.equals("SPARK")) {
      this.vel = PVector.random3D();
      this.vel.mult(random(5, 12));
      this.lifespan = 30;
      this.scale = random(2, 5);
    } else if (type.equals("WAVE")) {
      this.vel = new PVector(0,0,0);
      this.lifespan = 25; 
      this.scale = 10;
    } else if (type.equals("DARK_WAVE")) {
      this.vel = new PVector(0,0,0);
      this.lifespan = 40; 
      this.scale = 10;
    } else if (type.equals("DARK_SPARK")) {
      this.vel = PVector.random3D();
      this.vel.y -= 1; 
      this.vel.mult(random(10, 20));
      this.lifespan = 40;
      this.scale = random(4, 10);
    }
    this.maxLifespan = this.lifespan;
  }
  
  void update() {
    if (type.equals("SHARD")) {
      pos.add(vel);
      vel.y += 0.4;
      vel.mult(0.95);
      rotAngle += rotSpeed;
      if (random(1) < 0.5) {
         globalParticles.add(new Particle(pos, new PVector(0,0,0), color(0, 200, 255, 120), 100));
      }
    } else if (type.equals("SPARK")) {
      pos.add(vel);
      vel.mult(0.9);
    } else if (type.equals("DARK_SPARK")) {
      pos.add(vel);
      vel.mult(0.85); 
    } else if (type.equals("WAVE")) {
      scale += 40; 
    } else if (type.equals("DARK_WAVE")) {
      scale += 30; 
    }
    lifespan--;
  }
  
  boolean isDead() { return lifespan <= 0; }
  
  void display3D() {
    float alpha = map(lifespan, 0, maxLifespan, 0, 255);
    pushStyle();
    pushMatrix();
    translate(pos.x, pos.y, pos.z);
    
    resetShader();
    noTexture(); 
    noLights();
    
    if (type.equals("SHARD")) {
      rotate(rotAngle, rotAxis.x, rotAxis.y, rotAxis.z);
      noStroke(); 
      fill(0, 150, 255, alpha); 
      beginShape(TRIANGLES); vertex(-scale/2, -scale/2, 0); vertex( scale/2, -scale/2, 0); vertex( 0, scale/2, 0); endShape();
      
    } else if (type.equals("SPARK")) {
      stroke(200, 255, 255, alpha); strokeWeight(scale); point(0,0,0); noStroke();
      
    } else if (type.equals("DARK_SPARK")) {
      noStroke();
      fill(255, 50, 50, alpha); 
      rotateX(rotAngle); rotateY(rotAngle);
      box(scale);
      
    } else if (type.equals("WAVE")) {
      float angleToPlayer = atan2(player.pos.z - pos.z, player.pos.x - pos.x);
      rotateY(-angleToPlayer + HALF_PI);
      
      noStroke(); 
      fill(0, 200, 255, alpha); 
      drawRing(scale, 15);
      
    } else if (type.equals("DARK_WAVE")) {
      float angleToPlayer = atan2(player.pos.z - pos.z, player.pos.x - pos.x);
      rotateY(-angleToPlayer + HALF_PI);
      
      noStroke(); 
      fill(180, 0, 0, alpha); 
      drawRing(scale, 20); 
      
      fill(80, 0, 0, alpha); 
      drawRing(scale * 0.7, 40); 
    }
    lights();
    
    popMatrix();
    popStyle();
  }
  
  void drawRing(float diameter, float thickness) {
    float radius = diameter / 2.0;
    beginShape(QUAD_STRIP);
    for(int i = 0; i <= 36; i++) { 
        float angle = TWO_PI * i / 36.0;
        float c = cos(angle);
        float s = sin(angle);
        vertex(c * (radius - thickness/2), s * (radius - thickness/2), 0);
        vertex(c * (radius + thickness/2), s * (radius + thickness/2), 0);
    }
    endShape();
  }
}
