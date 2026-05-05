class Bullet {
  PVector pos;
  PVector vel;
  float speed;
  float size;
  float baseDamage;
  float currentDamage;
  String owner; 
 
  float mass;
  float distanceTraveled = 0;
  float gravityDrop;    
  float damageDropoff;  
  float minDamage;      

  Bullet(PVector startPos, PVector direction, float speed, String owner, float size, float baseDamage, float gravityDrop, float damageDropoff, float mass) {
    this.pos = startPos.copy();
    this.vel = direction.copy();
    this.vel.normalize();
    this.vel.mult(speed);
    this.speed = speed;
    this.owner = owner;
    this.size = size;
    
    this.mass = mass;
    
    this.baseDamage = baseDamage;
    this.currentDamage = baseDamage;
    this.minDamage = baseDamage * 0.2; 
    
    this.gravityDrop = gravityDrop;
    this.damageDropoff = damageDropoff;
  }

  void update() {
    pos.add(vel);
    distanceTraveled += vel.mag();
    if (owner.equals("player")) vel.y += gravityDrop; 
    
    if (distanceTraveled > 200) { 
       currentDamage -= damageDropoff;
       if (currentDamage < minDamage) currentDamage = minDamage;
    }
  }

  boolean isOffScreen() {
    return (pos.x < -50000 || pos.x > 50000 || pos.z < -50000 || pos.z > 50000 || pos.y > 100);
  }

  void display3D() {
    pushMatrix();
    translate(pos.x, pos.y, pos.z);
    float angleY = atan2(vel.x, vel.z);
    float horizDist = dist(0, 0, vel.x, vel.z);
    float angleX = atan2(-vel.y, horizDist); 
    rotateY(angleY); rotateX(angleX);
    noStroke();
    if (owner.equals("player")) { fill(255, 200, 50); emissive(255, 100, 0); } 
    else { fill(255, 50, 50); emissive(200, 0, 0); }
    box(size, size, size * 4);
    emissive(0, 0, 0); 
    popMatrix();
  }
}
