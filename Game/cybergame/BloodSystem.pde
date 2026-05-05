ArrayList<SimParticle> particleList = new ArrayList<SimParticle>();
final int MAX_PARTICLES = 80; 
final int MAX_GENERATION = 2; 

void updateAndDrawBlood() {
  resetShader(); 
  noTexture();
  int overLimit = particleList.size() - MAX_PARTICLES;
  if (overLimit > 0) {
     for (int i = 0; i < overLimit; i++) {
        if (particleList.get(i).lifespan > 5) particleList.get(i).lifespan = 5;
     }
  }

  for (int i = particleList.size() - 1; i >= 0; i--) {
    SimParticle p = particleList.get(i);
    p.update();
    p.drawMe();
    if (p.isDead) particleList.remove(i);
  }
}

class SimParticle {
  SimPhysics physics;
  Sim3DObject shape;
  
  boolean isPuddle = false;
  boolean isDead = false;
  boolean isArmor = false;
  boolean isSleeping = false;
  Enemy absorber = null; 
  float suctionSpeed = 0.5; 
  
  int generation = 0; 
  int lifespan = 1200; 
  float partSize;
  color partColor;
  
  int interactionTimer = 0; 
  
  SimParticle(PVector startPos, PVector impactVelocity, boolean armorMode) {
    this(startPos, impactVelocity, armorMode, random(6, 10), 0); 
  }

  SimParticle(PVector startPos, PVector impactVelocity, boolean armorMode, float size, int gen) {
    isArmor = armorMode;
    partSize = size;
    generation = gen;
    
    if (isArmor) {
      shape = new SimBox(partSize, partSize, partSize); 
      partColor = color(180, 180, 180); 
    } else {
      shape = new SimSphere(partSize); 
      partColor = color(200, 0, 0); 
    }
    
    shape.setTransform(1, 0, 0, 0, startPos);
    
    physics = new SimPhysics(shape, 1.0); 
    physics.location = startPos.copy();
    
    PVector clampedVel = impactVelocity.copy();
    if (clampedVel.y < -5.0) clampedVel.y = -5.0; 
    physics.velocity = clampedVel;
    
    physics.frictionAmount = isArmor ? 0.05 : 0.95; 
    
    interactionTimer = (generation == 0) ? 0 : 30;
    
    physics.timer.start(); 
  }

  void update() {
    lifespan--;
    if (lifespan < 0) isDead = true;
    if (interactionTimer > 0) interactionTimer--;
    if (absorber != null) {
       if (absorber.health <= 0) {
          absorber = null; 
          return;
       }
       if (!isArmor) partColor = color(255, 20, 60); 
       
       PVector target = new PVector(absorber.x, absorber.y_pos - 80, absorber.y);
       PVector dir = PVector.sub(target, physics.location);
       float dist = dir.mag();
       
       if (dist < 20) {
          if (absorber instanceof EnemyBloodmancer) {
             ((EnemyBloodmancer)absorber).addCharge(partSize);
          }
          isDead = true; 
       } 
       else {
          dir.normalize();
          suctionSpeed = lerp(suctionSpeed, 25.0, 0.05); 
          dir.mult(suctionSpeed);
          
          physics.location.add(dir);
          shape.setTranslation(physics.location);
          
          partSize = max(1.0, partSize * 0.97);
          if (shape instanceof SimSphere) ((SimSphere)shape).setRadius(partSize);
       }
    } 
    else {
      if (isPuddle && physics.velocity.magSq() < 0.25) isSleeping = true;
      else isSleeping = false;
  
      if (!isSleeping) {
         if (!isPuddle) physics.addForce(new PVector(0, 150.0, 0)); 
         
         physics.update();
         
         if (!isPuddle && physics.location.y >= 20) handleFloorCollision();
         if (isPuddle && !isArmor) physics.location.y = 19.9;
      }
      
      if (isPuddle && !isArmor) checkInteraction();
    }
  }

  void handleFloorCollision() {
    if (isArmor) {
      if (abs(physics.velocity.y) < 2.0) {
         physics.location.y = 19.5 - partSize/2; 
         physics.velocity.y = 0;
         isPuddle = true; 
      } else {
         physics.location.y = 19.5; 
         physics.velocity.y *= -0.4; 
         physics.velocity.x *= 0.6;  
         physics.velocity.z *= 0.6;
      }
    } else {
      if (generation == 0) {
         triggerSplatter(physics.location.x, physics.location.z, true); 
         return; 
      }
      
      isPuddle = true;
      physics.location.y = 19.9; 
      physics.velocity.y = 0; 
      physics.velocity.x *= 0.5; 
      physics.velocity.z *= 0.5;
      
      SimBox flatPuddle = new SimBox(partSize * 3.0, 1, partSize * 3.0);
      physics.simObject = flatPuddle; 
      shape = flatPuddle; 
    }
  }
  
  void checkInteraction() {
     if (interactionTimer > 0) return; 

     for (Enemy e : enemies) {
        if (e instanceof EnemyShooter) continue; 
        
        float combinedRadius = e.size/2 + partSize * 2;
        float distSq = (physics.location.x - e.x)*(physics.location.x - e.x) + (physics.location.z - e.y)*(physics.location.z - e.y);
        
        if (distSq < combinedRadius * combinedRadius) {
           processCollision(e.x, e.y);
           return; 
        }
      }
      
      float pDistSq = (physics.location.x - player.pos.x)*(physics.location.x - player.pos.x) + (physics.location.z - player.pos.z)*(physics.location.z - player.pos.z);
      if (pDistSq < 2500 + (partSize*partSize*4)) { 
           processCollision(player.pos.x, player.pos.z);
      }
  }
  
  void processCollision(float kickerX, float kickerZ) {
    if (generation < MAX_GENERATION) triggerSplatter(kickerX, kickerZ, false);
    else triggerSlide(kickerX, kickerZ);
  }
  
  void triggerSlide(float kickerX, float kickerZ) {
      isSleeping = false; 
      PVector kickDir = PVector.sub(physics.location, new PVector(kickerX, 20, kickerZ));
      kickDir.normalize();
      kickDir.y = 0; 
      kickDir.mult(300.0); 
      physics.addForce(kickDir);
      interactionTimer = 20; 
  }
  
  void triggerSplatter(float interactorX, float interactorZ, boolean isAuto) {
      isDead = true; 
      PVector dir;
      if (isAuto) {
         dir = physics.velocity.copy();
         dir.y = 0;
         if (dir.mag() < 0.1) dir = PVector.random2D(); 
         dir.normalize();
      } else {
         dir = PVector.sub(physics.location, new PVector(interactorX, 20, interactorZ));
         dir.normalize();
      }
      
      int chunks = (int)random(2, 4);
      for(int i=0; i<chunks; i++) {
         PVector splashVel = dir.copy();
         splashVel.x += random(-1.5, 1.5);
         splashVel.z += random(-1.5, 1.5);
         
         float power = isAuto ? random(25, 40) : random(15, 25); 
         splashVel.mult(power); 
         splashVel.y = -random(10, 30);  
         
         PVector spawnPos = physics.location.copy();
         spawnPos.y = 15; 
         
         float newSize = partSize * 0.8;
         particleList.add(new SimParticle(spawnPos, splashVel, false, newSize, generation + 1));
      }
  }

  void drawMe() {
    pushStyle();
    noStroke(); 
    
    float alpha = 255;
    if (lifespan < 100) alpha = map(lifespan, 0, 100, 0, 255);
    
    fill(partColor, alpha);
    if (absorber != null && !isArmor) {
       emissive(255, 0, 0); 
    } 
    else if (isArmor) {
       emissive(50); 
    } 
    else {
       emissive(100, 0, 0); 
    }
    
    physics.drawMe();
    
    emissive(0); 
    popStyle();
  }
}
