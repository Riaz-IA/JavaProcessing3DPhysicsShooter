class EnemyBloodmancer extends Enemy {

  ArrayList<BloodCharge> charges = new ArrayList<BloodCharge>();
  int maxCharges = 20;       
  float suckRange = 300.0; 

  int attackCooldown = 0;
  int attackDelay = 120;     
  float spinSpeed = 0.0;     
  
  EnemyBloodmancer(float startX, float startY) {
    super(startX, startY);
    health = 350; 
    healthnum = health;
    size = 80;    
    speed = 0.8;            
    
    enemyImg = loadImage("bad_guy_bloodmancer.png");
    
    // Safety Fallback
    if (enemyImg == null) {
       enemyImg = createImage(60, 80, ARGB);
       enemyImg.loadPixels();
       for(int i=0; i<enemyImg.pixels.length; i++) enemyImg.pixels[i] = color(100, 0, 0); 
       enemyImg.updatePixels();
    }
  }

  @Override
  void update(float playerX, float playerZ, ArrayList<Enemy> enemies) {
    if (health <= 0) return;
    
    super.update(playerX, playerZ, enemies);
    
    if (attackCooldown > 0) attackCooldown--;
    
    if (charges.size() < maxCharges) suckBlood();
    
    if (charges.size() > 5 && attackCooldown <= 0) {
       float distToPlayer = dist(x, y, playerX, playerZ);
       if (distToPlayer < 500) fireBloodShotgun();
    }
    
    updateCharges();
  }

  void suckBlood() {
    for (int i = particleList.size() - 1; i >= 0; i--) {
      SimParticle p = particleList.get(i);
      
      if (p.isPuddle && !p.isArmor && !p.isDead && p.absorber == null) {
         float d = dist(x, y, p.physics.location.x, p.physics.location.z);
         if (d < suckRange) {
            p.absorber = this;
            p.isPuddle = false;
            p.shape = new SimSphere(p.partSize);
            p.physics.simObject = p.shape;
         }
      }
    }
  }
  
  void addCharge(float size) {
     if (charges.size() < maxCharges) {
         charges.add(new BloodCharge(size));
     }
  }
  
  void fireBloodShotgun() {
    attackCooldown = attackDelay; 
    
    PVector myPos = new PVector(x, y_pos - 60, y); 
    PVector targetPos = player.pos.copy();
    targetPos.y -= 30; 
    PVector dirToPlayer = PVector.sub(targetPos, myPos);
    
    float totalSpreadAngle = radians(60); 
    float startAngle = -totalSpreadAngle / 2.0;
    float angleStep = totalSpreadAngle / (float)charges.size();
    
    float baseAngle = atan2(dirToPlayer.z, dirToPlayer.x);
    
    for (int i = 0; i < charges.size(); i++) {
       float currentAngle = baseAngle + startAngle + (angleStep * i);
       PVector bulletDir = new PVector(cos(currentAngle), 0, sin(currentAngle));
       bulletDir.y = random(-0.1, 0.1); 
       bulletDir.normalize();
       
       enemyBullets.add(new Bullet(myPos, bulletDir, 18, "enemy", 9, 8, 0, 0, 1.5));
    }
    
    charges.clear();
    spinSpeed = 0;
  }
  
  void updateCharges() {
    if (charges.size() > 0) spinSpeed = lerp(spinSpeed, 0.1, 0.05);
    else spinSpeed = lerp(spinSpeed, 0, 0.1);
    
    float time = millis() * 0.005;
    
    for (int i = 0; i < charges.size(); i++) {
       BloodCharge c = charges.get(i);
       
       float angleOffset = (TWO_PI / charges.size()) * i;
       float r = 55; 
       
       float cx = cos(time * 2 + angleOffset) * r;
       float cz = sin(time * 2 + angleOffset) * r;
       float cy = sin(time * 4 + angleOffset) * 10; 
       
       c.relPos.set(cx, -100 + cy, cz); 
    }
  }

  @Override
  void displaySprite() {
    super.displaySprite();
    noTexture();   
    resetShader(); 
    
    pushMatrix();
    translate(x, y_pos, y);
    
    for (BloodCharge c : charges) {
       pushMatrix();
       translate(c.relPos.x, c.relPos.y, c.relPos.z);
       
       noStroke();
       fill(255, 0, 0);       
       emissive(255, 0, 0);
       
       sphere(c.size);
       
       popMatrix();
    }
    
    emissive(0); 
    popMatrix();
    shader(alphaTestShader);
  }
  
  class BloodCharge {
    PVector relPos = new PVector();
    float size;
    BloodCharge(float s) { size = s; }
  }
  
  @Override void drawHealthBar3D() { super.drawHealthBar3D(); }
  @Override void checkAttack(Player p) { }
}
