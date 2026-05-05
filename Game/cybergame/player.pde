import com.jogamp.newt.opengl.GLWindow;

class Player {
  PVector pos;
  int size, health;
  boolean[] keys = new boolean[8];
  
  float yaw = 0, pitch = 0;
  float moveSpeed = 4;
  float mouseSensitivity = 0.002;
  
  float y_velocity = 0;
  final float GRAVITY = 0.1;
  float jumpForce = -6.0;
  boolean isGrounded = false;
  PVector velocityXZ = new PVector(0, 0);
  float groundFriction = 0.2;
  float airAccel = 0.8;
  float maxSpeed = 15.0;
  
  boolean shieldUnlocked = false;

  Weapon activeWeapon;
  Weapon[] inventory = new Weapon[9];
  int score = 0, wave = 1;
  long lastFireTime = 0;
  
  PApplet applet; 
  
  float shield = 0, maxShield = 50, shieldRegenRate = 0.5f, shieldDelay = 120, shieldTimer = 0;
  
  Player(float startX, float startY, float startZ, int playerSize, int playerHealth, PApplet applet) {
    this.pos = new PVector(startX, startY, startZ);
    this.size = playerSize;
    this.health = playerHealth;
    this.applet = applet;
    reset();
  }
  
  void reset() {
    health = 100;
    shield = 0;
    score = 0;
    wave = 1;
    pos.set(0, 0, 0); 
    yaw = 0;
    pitch = 0;
    y_velocity = 0;
    
    inventory = new Weapon[9];
    inventory[0] = new Weapon(1, "Pistol", 200, false, 25, 10, 15, "lasergun.mp3", applet);
    activeWeapon = inventory[0];
    velocityXZ.set(0, 0);
  }

  void handleMouseLook() {
    if (!applet.focused) return;

    int centerX = applet.width / 2;
    int centerY = applet.height / 2;
    if (applet.mouseX == centerX && applet.mouseY == centerY) {
      return;
    }
    float deltaX = applet.mouseX - centerX;
    float deltaY = applet.mouseY - centerY;
    yaw += deltaX * mouseSensitivity;
    pitch -= deltaY * mouseSensitivity;
    pitch = constrain(pitch, -HALF_PI + 0.1, HALF_PI - 0.1);
    centerMouse(); 
  }

  void centerMouse() {
    Object nativeSurface = applet.getSurface().getNative();
    int windowX = 0, windowY = 0;
    if (nativeSurface instanceof GLWindow) {
      GLWindow glWindow = (GLWindow) nativeSurface;
      windowX = glWindow.getX();
      windowY = glWindow.getY();
    } else if (nativeSurface instanceof java.awt.Component) {
      java.awt.Component comp = (java.awt.Component) nativeSurface;
      windowX = comp.getLocationOnScreen().x;
      windowY = comp.getLocationOnScreen().y;
    }
    robot.mouseMove(windowX + applet.width / 2, windowY + applet.height / 2);
  }

  void move() {
    if (!noclip) { 
      y_velocity += GRAVITY;
      pos.y += y_velocity;

      float groundHeight = getHeightAt(pos.x, pos.z);
      if (pos.y >= groundHeight) {
        pos.y = groundHeight;
        y_velocity = 0;
        isGrounded = true;
      } else {
        isGrounded = false;
      }
      if (isGrounded && keys[5]) {
        y_velocity = jumpForce;
        isGrounded = false;
      }
      PVector wishDir = new PVector(0, 0);
      if (keys[0]) { wishDir.x += cos(yaw); wishDir.y += sin(yaw); }
      if (keys[2]) { wishDir.x -= cos(yaw); wishDir.y -= sin(yaw); }
      if (keys[1]) { wishDir.x -= cos(yaw + HALF_PI); wishDir.y -= sin(yaw + HALF_PI); }
      if (keys[3]) { wishDir.x += cos(yaw + HALF_PI); wishDir.y += sin(yaw + HALF_PI); }
      
      if (wishDir.magSq() > 0) {
        wishDir.normalize();
      }
      if (isGrounded) {
        velocityXZ.x = lerp(velocityXZ.x, wishDir.x * moveSpeed, groundFriction);
        velocityXZ.y = lerp(velocityXZ.y, wishDir.y * moveSpeed, groundFriction);
      } else {
        float currentSpeedInWishDir = velocityXZ.x * wishDir.x + velocityXZ.y * wishDir.y;
        float addSpeed = moveSpeed - currentSpeedInWishDir;
        
        if (addSpeed > 0) {
          float accelSpeed = min(airAccel, addSpeed);
          velocityXZ.x += wishDir.x * accelSpeed;
          velocityXZ.y += wishDir.y * accelSpeed;
        }
        if (velocityXZ.magSq() > (maxSpeed * maxSpeed)) {
          velocityXZ.normalize();
          velocityXZ.mult(maxSpeed);
        }
      }
      PVector nextPosX = new PVector(pos.x + velocityXZ.x, pos.y, pos.z);
      if (!checkWallCollision(nextPosX)) {
        pos.x += velocityXZ.x;
      } else { 
        velocityXZ.x = 0; 
      }

      PVector nextPosZ = new PVector(pos.x, pos.y, pos.z + velocityXZ.y); 
      if (!checkWallCollision(nextPosZ)) {
        pos.z += velocityXZ.y;
      } else { 
        velocityXZ.y = 0; 
      }
      
    } else {
      float flySpeed = moveSpeed * 3;
      PVector forwardDir = new PVector(cos(yaw) * cos(pitch), -sin(pitch), sin(yaw) * cos(pitch));
      forwardDir.normalize();
      if (keys[0]) pos.add(PVector.mult(forwardDir, flySpeed));
      if (keys[2]) pos.sub(PVector.mult(forwardDir, flySpeed));
      PVector rightDir = new PVector(cos(yaw + HALF_PI), 0, sin(yaw + HALF_PI));
      rightDir.normalize();
      if (keys[1]) pos.sub(PVector.mult(rightDir, flySpeed));
      if (keys[3]) pos.add(PVector.mult(rightDir, flySpeed));
      if (keys[6]) pos.y += flySpeed; 
      if (keys[7]) pos.y -= flySpeed; 
    }
  }
  
  boolean checkWallCollision(PVector p) {
    float halfPlayer = size / 2;
    for (Wall w : walls) {
       float halfWall = w.size / 2;
       if (p.x + halfPlayer > w.pos.x - halfWall && p.x - halfPlayer < w.pos.x + halfWall &&
           p.z + halfPlayer > w.pos.z - halfWall && p.z - halfPlayer < w.pos.z + halfWall) {
         return true;
       }
    }
    return collidesWithPillar(p);
  }

  boolean collidesWithPillar(PVector p) {
    float pillarTop = -60;
    float playerHeight = 70; 
    float collisionMargin = 5; 
    boolean standingOnStair = false;
    
    for(Stair s : stairs) {
      if (s.getHeightAt(p.x, p.z) > -9999) { standingOnStair = true; break; }
    }

    for (Pillar pillar : pillars) {
      float halfPillar = pillar.size / 2 - collisionMargin; 
      
      if (p.x + size/2 > pillar.pos.x - halfPillar &&
          p.x - size/2 < pillar.pos.x + halfPillar &&
          p.z + size/2 > pillar.pos.z - halfPillar &&
          p.z - size/2 < pillar.pos.z + halfPillar) {
            
         if (standingOnStair) return false;
         if (p.y <= pillarTop + 25) { 
           return false; 
         }
         return true; 
      }
    }
    return false;
  }
  
  void update() { regenerateShield(); activeWeapon.update(pos, yaw, pitch); }
  boolean dead() { return this.health <= 0; }
  boolean checkBulletCollision(Bullet b) { float d = dist(pos.x, pos.z, b.pos.x, b.pos.z); if (d < size / 2) { takeDamage(b.currentDamage); return true; } return false; }
  void takeDamage(float damage) { shieldTimer -= 200; if (shield > 0) { shield -= damage; if (shield < 0) { health += shield; shield = 0; } } else { health -= damage; } health = max(0, health); }
  void regenerateShield() { if (score >= 10 && shield < maxShield) { shieldTimer++; if (shieldTimer >= shieldDelay) { shield = min(maxShield, shield + shieldRegenRate); } } }
  void increaseScore() { 
      score++; 
      if (score >= 2 && inventory[1] == null) { inventory[1] = new Weapon(2, "Shotgun", 500, true, 20, 8, 6, "lasergun.mp3", applet); setUnlockMessage("Shotgun Unlocked!"); } 
      if (score >= 5 && inventory[2] == null) { inventory[2] = new Weapon(3, "Super Shotgun", 800, true, 18, 8, 3, "lasergun.mp3", applet); setUnlockMessage("Super Shotgun Unlocked!"); } 
      if (score >= 7 && inventory[3] == null) { inventory[3] = new Weapon(4, "Burst Rifle", 500, false, 22, 10, 15, "lasergun.mp3", applet); setUnlockMessage("Burst Rifle Unlocked!"); } 
      if (score >= 9 && inventory[4] == null) { inventory[4] = new Weapon(5, "Minigun", 45, false, 20, 5, 20, "lasergun.mp3", applet); setUnlockMessage("Minigun Unlocked!"); } 
      if (score >= 10 && !shieldUnlocked) { 
          shieldUnlocked = true;
          shield = maxShield; 
          setUnlockMessage("Shield Unlocked!"); 
      } 
  }
  void setUnlockMessage(String message) { unlockMessage = message; unlockMessageStartTime = millis(); showUnlockMessage = true; }
  void changeWeapon(int weaponNumber) { if (weaponNumber >= 1 && weaponNumber <= 9 && inventory[weaponNumber - 1] != null) { activeWeapon = inventory[weaponNumber - 1]; } }
}
