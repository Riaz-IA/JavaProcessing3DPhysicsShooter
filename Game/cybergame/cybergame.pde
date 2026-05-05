import java.awt.Robot;
import java.awt.AWTException;
import java.awt.Rectangle;
import java.util.List;
import java.util.ArrayList;

import processing.sound.*;
import ddf.minim.*;


int gameState = 0; // 0: Main Menu, 1: Gameplay, 2: Game Over
Rectangle startButton;
Rectangle restartButton;

Robot robot;
PShape skybox;
PShader alphaTestShader;
PShape enemyShooterModel;
WaveManager waveManager;

final float TILE_SIZE = 200;
boolean showGrid = true;
boolean noclip = false;


boolean introSequence = false;
long introStartTime = 0;
final int INTRO_DURATION = 5000; 

ArrayList<Particle> globalParticles = new ArrayList<Particle>();
PImage particleTexture; 
ArrayList<ShatteredPiece> globalShatterEffects = new ArrayList<ShatteredPiece>();


ArrayList<Pillar> pillars = new ArrayList<Pillar>();
ArrayList<Wall> walls = new ArrayList<Wall>(); 
ArrayList<Stair> stairs = new ArrayList<Stair>(); 
ArrayList<Mound> mounds = new ArrayList<Mound>();

boolean[][] levelGrid;
float[][] heightGrid;
int levelWidth = 40; 
int levelHeight = 40;


PImage gameOverImg, floorImg;
PImage pistolImg, shotgunImg, superShotgunImg, burstRifleImg, minigunImg;
boolean paused = false;
int spawnTimer = 400;

String unlockMessage = "";
long unlockMessageStartTime = 0;
boolean showUnlockMessage = false;

ArrayList<Bullet> bullets = new ArrayList<Bullet>();
ArrayList<Bullet> enemyBullets = new ArrayList<Bullet>();
ArrayList<Medkit> medkits = new ArrayList<Medkit>();
ArrayList<Enemy> enemies = new ArrayList<Enemy>();
static ArrayList<EnemyShooter> shooterHive = new ArrayList<EnemyShooter>();

SoundFile themeSound, playerDeathSound, bossSpawnSound;
Player player;

void setup() {
  frameRate(144);
  size(1400, 900, P3D); // change the res if the weird ntu monitors dont fit it (all the UI should scale anyway)
  hint(ENABLE_TEXTURE_MIPMAPS); 
  ((PGraphicsOpenGL)g).textureSampling(3);
  try {
    robot = new Robot();
  } catch (AWTException e) {
    e.printStackTrace();
  }
  
  textureWrap(REPEAT);
  
  alphaTestShader = loadShader("alphaTest.frag", "alphaTest.vert");
  enemyShooterModel = loadShape("enemyshooter.obj");
  

  particleTexture = createParticleTexture();

  floorImg = loadImage("floor.jpg");
  gameOverImg = loadImage("game_over.png");
  pistolImg = loadImage("pistol.png");
  shotgunImg = loadImage("shotgun.png");
  superShotgunImg = loadImage("supershotgun.png");
  burstRifleImg = loadImage("burstrifle.png");
  minigunImg = loadImage("minigun.png");
  
  player = new Player(width / 2, 0, height / 2, 40, 100, this);
  
  PImage skyTexture = loadImage("sky.jpeg");
  skybox = createShape(SPHERE, 50000);
  skybox.scale(1, 1, 1);
  skybox.setTexture(skyTexture);
  skybox.setStroke(false);
  
  startButton = new Rectangle(width/2 - 100, height/2 - 25, 200, 50);
  restartButton = new Rectangle(width/2 - 100, height/2 + 50, 200, 50);
  
  generateLevel();

  waveManager = new WaveManager();

  themeSound = new SoundFile(this, "theme.mp3");
  themeSound.amp(2.0);
  bossSpawnSound = new SoundFile(this, "bosspawn.ogg");
  bossSpawnSound.amp(0.2);
  playerDeathSound = new SoundFile(this, "playerdeath.ogg");
  themeSound.loop();
}

PImage createParticleTexture() {
  PGraphics pg = createGraphics(64, 64);
  pg.beginDraw();
  pg.background(0, 0);
  pg.noStroke();
  for(int i=32; i>0; i--) {
    float alpha = map(i, 32, 0, 0, 255);
    pg.fill(255, alpha);
    pg.ellipse(32, 32, i*2, i*2);
  }
  pg.endDraw();
  return pg.get();
}

void draw() {
  switch(gameState) {
    case 0: 
      drawMainMenu(); 
      break;
    case 1: 
      drawGameplay(); 
      break;
    case 2: 
      drawGameOverScreen(); 
      break;
  }
}


void resetGame() {
  player.reset();
  enemies.clear();
  bullets.clear();
  enemyBullets.clear();
  medkits.clear();
  globalParticles.clear();
  particleList.clear();
  shooterHive.clear(); 
  
  generateLevel();
  waveManager = new WaveManager();
  introSequence = true;
  introStartTime = millis();
}

void drawMainMenu() {
  startButton.x = width/2 - startButton.width/2;
  startButton.y = height/2 - startButton.height/2;
  cursor(ARROW);
  background(20, 20, 30);
  textAlign(CENTER, CENTER);
  textSize(64);
  fill(200, 50, 100);
  text("CYBERGAME", width/2, height/3);
  if (startButton.contains(mouseX, mouseY)) {
    fill(255, 100, 150);
  } else {
    fill(200, 50, 100);
  }
  rect(startButton.x, startButton.y, startButton.width, startButton.height);
  textSize(32);
  fill(255);
  text("START", width/2, startButton.y + startButton.height/2 - 4);
}

void drawGameOverScreen() {
  restartButton.x = width/2 - restartButton.width/2;
  restartButton.y = height/2 + 50; 
  cursor(ARROW);
  background(30, 10, 10); 
  textAlign(CENTER, CENTER);
  textSize(64);
  fill(255, 50, 50);
  text("GAME OVER", width/2, height/3);
  textSize(24);
  fill(200);
  text("Wave Reached: " + player.wave + "   |   Final Score: " + player.score, width/2, height/3 + 60);
  if (restartButton.contains(mouseX, mouseY)) {
    fill(255, 100, 100);
  } else {
    fill(200, 50, 50);
  }
  rect(restartButton.x, restartButton.y, restartButton.width, restartButton.height);
  
  textSize(32);
  fill(255);
  text("RESTART", width/2, restartButton.y + restartButton.height/2 - 4);
}

void drawGameplay() {
  if (!paused && !introSequence) {
    player.move();
    if (robot != null) player.handleMouseLook();
    player.update();
    
    updateLogic(); 
    waveManager.update();
    hint(DISABLE_DEPTH_MASK);
    for (int i = globalShatterEffects.size() - 1; i >= 0; i--) {
     ShatteredPiece sp = globalShatterEffects.get(i);
     sp.update();
     sp.display3D();
     if (sp.isDead()) globalShatterEffects.remove(i);
    }
    hint(ENABLE_DEPTH_MASK);
    for (int i = globalParticles.size() - 1; i >= 0; i--) {
      Particle p = globalParticles.get(i);
      p.update();
      if (p.isDead()) globalParticles.remove(i);
    }
  }
  
  if(introSequence) noCursor(); 
  else if(!paused) noCursor();
  else cursor(ARROW);

  background(20);
  perspective(PI / 2.0, float(width)/float(height), 0.1, 60000); 

  // camera
  float camX, camY, camZ, lookX, lookY, lookZ;

  if (introSequence) {
    float timePassed = millis() - introStartTime;
    float t = constrain(timePassed / INTRO_DURATION, 0, 1);
    t = 1 - pow(1 - t, 3); 
    
    if (robot!= null) player.centerMouse();

    camX = player.pos.x;
    camY = lerp(-2000, player.pos.y - 40, t);
    camZ = player.pos.z;
    
    float endLookX = camX + cos(player.yaw) * cos(player.pitch);
    float endLookY = (player.pos.y - 40) - sin(player.pitch);
    float endLookZ = camZ + sin(player.yaw) * cos(player.pitch);
    
    lookX = lerp(camX, endLookX, t);
    lookY = lerp(camY + 500, endLookY, t); 
    lookZ = lerp(camZ + 1, endLookZ, t); 
    
    if (timePassed >= INTRO_DURATION) introSequence = false;
  } else {
    float bobOffset = 0;
    if (player.keys[0] || player.keys[1] || player.keys[2] || player.keys[3]) {
      bobOffset = sin(frameCount * 0.1) * 2.0;
    }
    camX = player.pos.x;
    camY = player.pos.y - 40 + bobOffset;
    camZ = player.pos.z;
    
    if (player.keys[4] && !noclip) {
        player.activeWeapon.fire(player.pos, player.yaw, player.pitch, camY);
    }
    
    float dirX = cos(player.yaw) * cos(player.pitch);
    float dirY = sin(player.pitch);
    float dirZ = sin(player.yaw) * cos(player.pitch);
    lookX = camX + dirX;
    lookY = camY - dirY;
    lookZ = camZ + dirZ;
  }

  camera(camX, camY, camZ, lookX, lookY, lookZ, 0, 1, 0);
  
  pushMatrix();
  translate(camX, camY, camZ);
  noLights();
  shape(skybox);
  popMatrix();
  
  drawEnvironment();
  
  ambientLight(150, 150, 150);
  directionalLight(100, 100, 100, -1, -1, -1);
  
  for (Pillar p : pillars) p.draw();
  for (Mound m : mounds) m.draw();
  for (Wall w : walls) w.draw();
  for (Stair s : stairs) s.draw();
  
  shader(alphaTestShader);
  for (Enemy e : enemies) { if (e instanceof EnemyShooter) e.displaySprite(); }
  for (Enemy e : enemies) { if (!(e instanceof EnemyShooter)) e.displaySprite(); }
  resetShader(); 
  for (Medkit m : medkits) m.display3D();
  
  for (Bullet b : bullets) b.display3D();
  for (Bullet b : enemyBullets) b.display3D();
  updateAndDrawBlood();
  renderParticles(camX, camY, camZ);
  
  if (!introSequence) {
    for (Enemy e : enemies) e.drawHealthBar3D();
    
    hint(DISABLE_DEPTH_TEST);
    drawViewModel(0);
    camera();
    ortho();
    drawHUD();
    hint(ENABLE_DEPTH_TEST);
  }
}

void renderParticles(float cx, float cy, float cz) {
  if (globalParticles.isEmpty()) return;
  
  hint(DISABLE_DEPTH_MASK);
  noLights();
  blendMode(ADD); 
  
  PVector camPos = new PVector(cx, cy, cz);
  
  beginShape(QUADS);
  if(particleTexture != null) texture(particleTexture);
  noStroke();
  
  for (Particle p : globalParticles) {
     PVector toCam = PVector.sub(camPos, p.pos); 
     PVector right, up;
     float speed = p.vel.mag();
     
     if (speed > 1.0) {
       up = p.vel.copy();
       up.normalize();
       right = toCam.cross(up);
       right.normalize();
       float width = p.size; 
       float length = p.size + (speed * 1.5);
       
       right.mult(width);
       up.mult(length);
       
     } else {
       toCam.normalize();
       right = toCam.cross(new PVector(0, 1, 0));
       right.normalize();
       up = right.cross(toCam);
       up.normalize();
       right.mult(p.size);
       up.mult(p.size);
     }
     
     tint(p.col); 
     
     vertex(p.pos.x - right.x - up.x, p.pos.y - right.y - up.y, p.pos.z - right.z - up.z, 0, 0);
     vertex(p.pos.x + right.x - up.x, p.pos.y + right.y - up.y, p.pos.z + right.z - up.z, 64, 0);
     vertex(p.pos.x + right.x + up.x, p.pos.y + right.y + up.y, p.pos.z + right.z + up.z, 64, 64);
     vertex(p.pos.x - right.x + up.x, p.pos.y - right.y + up.y, p.pos.z - right.z + up.z, 0, 64);
  }
  
  endShape();
  noTint(); 
  blendMode(BLEND); 
  hint(ENABLE_DEPTH_MASK); 
  lights();
}

void updateLogic() {
  for (Enemy e : enemies) e.update(player.pos.x, player.pos.z, enemies);
  for (Bullet b : bullets) b.update();
  for (Bullet b : enemyBullets) b.update();
  checkCollisions();
}

void checkCollisions() {
  for (int j = bullets.size() - 1; j >= 0; j--) {
    Bullet b = bullets.get(j);
    boolean hit = false;
    for (Wall w : walls) { if (b.pos.x > w.pos.x - w.size/2 && b.pos.x < w.pos.x + w.size/2 && b.pos.z > w.pos.z - w.size/2 && b.pos.z < w.pos.z + w.size/2) { bullets.remove(j); hit = true; break; } }
    if(hit) continue;
    for (Pillar p : pillars) { if (b.pos.x > p.pos.x - p.size/2 && b.pos.x < p.pos.x + p.size/2 && b.pos.z > p.pos.z - p.size/2 && b.pos.z < p.pos.z + p.size/2 && b.pos.y > -60 && b.pos.y < 20) { bullets.remove(j); hit = true; break; } }
    if (hit) continue;
    for (Mound m : mounds) { float h = m.getHeightAt(b.pos.x, b.pos.z); if (h > -9999 && b.pos.y > h && b.pos.y < 20) { bullets.remove(j); hit = true; break; } }
    if (hit) continue;
    for (Stair s : stairs) { float h = s.getHeightAt(b.pos.x, b.pos.z); if (h > -9999 && b.pos.y > h && b.pos.y < 20) { bullets.remove(j); hit = true; break; } }
    if (hit) continue;
    for (int i = enemies.size() - 1; i >= 0; i--) { Enemy e = enemies.get(i); if (e.checkBulletCollision(b)) { bullets.remove(j); if (e.health <= 0) { enemyKilled(e); player.increaseScore(); } break; } }
  }
  for (int i = enemyBullets.size() - 1; i >= 0; i--) { 
    Bullet b = enemyBullets.get(i); 
    if (b.isOffScreen()) { 
    enemyBullets.remove(i); 
    continue; } 
  boolean hit = false; 
  for (Wall w : walls) { 
  if (b.pos.x > w.pos.x - w.size/2 && b.pos.x < w.pos.x + w.size/2 && b.pos.z > w.pos.z - w.size/2 && b.pos.z < w.pos.z + w.size/2) { 
    enemyBullets.remove(i); 
    hit = true; 
    break; } } 
    if(hit) continue; 
    for (Pillar p : pillars) { 
      if (b.pos.x > p.pos.x - p.size/2 && b.pos.x < p.pos.x + p.size/2 && b.pos.z > p.pos.z - p.size/2 && b.pos.z < p.pos.z + p.size/2 && b.pos.y > -60 && b.pos.y < 20) { 
        enemyBullets.remove(i); 
        hit = true; 
        break; } } 
        if(hit) continue; 
      for (Mound m : mounds) { 
        float mh = m.getHeightAt(b.pos.x, b.pos.z);
        if (mh > -9999 && b.pos.y > mh && b.pos.y < 20) { 
        enemyBullets.remove(i); hit = true; 
      break; } } 
      if(hit) continue; 
    if (player.checkBulletCollision(b)) { enemyBullets.remove(i); 
    if (player.dead()) { gameState = 2; playerDeathSound.play(); } } }
      for (Enemy e : enemies) {
    float d = dist(player.pos.x, player.pos.z, e.x, e.y);
    float minDist = e.size/2 + player.size/2;
    
    if (d < minDist) {
       if (e instanceof Tank) {
         e.checkCollision(player.pos.x, player.pos.z, player.size);
       } else {
         PVector push = new PVector(player.pos.x - e.x, 0, player.pos.z - e.y);
         push.normalize();
         push.mult(0.5); 
         player.pos.add(push);
       }
    }
    e.checkAttack(player);
  }
  for (int i = medkits.size() - 1; i >= 0; i--) { Medkit m = medkits.get(i); if (m.collidesWith(player)) { medkits.remove(i); player.health = min(100, player.health + m.healValue); } }
}

float getHeightAt(float x, float z) {
  for (Stair s : stairs) {
    float h = s.getHeightAt(x, z);
    if (h > -9999) return h;
  }
  for (Mound m : mounds) {
    float h = m.getHeightAt(x, z);
    if (h > -9999) return h;
  }
  float worldOffsetX = (levelWidth / 2.0) * TILE_SIZE;
  float worldOffsetZ = (levelHeight / 2.0) * TILE_SIZE;
  int gridX = (int)((x + worldOffsetX) / TILE_SIZE);
  int gridY = (int)((z + worldOffsetZ) / TILE_SIZE);
  
  if (gridX >= 0 && gridX < levelWidth && gridY >= 0 && gridY < levelHeight) {
      if (levelGrid[gridX][gridY]) {
         return -60;
      }
  }
  
  return 20;
}

boolean hasLineOfSight(PVector start, PVector end) {
  PVector dir = PVector.sub(end, start);
  float totalDist = dir.mag();
  dir.normalize();
  int steps = (int)(totalDist / 20);
  
  float startY = getHeightAt(start.x, start.z);
  float endY = getHeightAt(end.x, end.z);
  
  for (int i = 1; i < steps; i++) {
    PVector p = PVector.add(start, PVector.mult(dir, i * 20));
    float expectedY = lerp(startY, endY, (float)i / steps);
    float actualFloorY = getHeightAt(p.x, p.z);
    if (actualFloorY < expectedY - 15) { 
      return false;
    }
  }
  return true;
}

ArrayList<PVector> findPath(PVector startPos, PVector targetPos) {
    ArrayList<PVector> path = new ArrayList<PVector>();
    float worldOffsetX = (levelWidth / 2.0) * TILE_SIZE;
    float worldOffsetZ = (levelHeight / 2.0) * TILE_SIZE;

    int startX = (int) constrain((startPos.x + worldOffsetX) / TILE_SIZE, 0, levelWidth - 1);
    int startY = (int) constrain((startPos.z + worldOffsetZ) / TILE_SIZE, 0, levelHeight - 1);
    int endX = (int) constrain((targetPos.x + worldOffsetX) / TILE_SIZE, 0, levelWidth - 1);
    int endY = (int) constrain((targetPos.z + worldOffsetZ) / TILE_SIZE, 0, levelHeight - 1);

    if (startX <= 0 || startX >= levelWidth - 1 || startY <= 0 || startY >= levelHeight - 1) return path;
    if (endX <= 0 || endX >= levelWidth - 1 || endY <= 0 || endY >= levelHeight - 1) return path;

    Node startNode = new Node(startX, startY);
    Node endNode = new Node(endX, endY);

    ArrayList<Node> openSet = new ArrayList<Node>();
    ArrayList<Node> closedSet = new ArrayList<Node>();
    openSet.add(startNode);

    int loops = 0;
    while (openSet.size() > 0) {
        loops++;
        if (loops > 1000) return path; 

        Node currentNode = openSet.get(0);
        for (int i = 1; i < openSet.size(); i++) {
            if (openSet.get(i).fCost() < currentNode.fCost() || (openSet.get(i).fCost() == currentNode.fCost() && openSet.get(i).hCost < currentNode.hCost)) {
                currentNode = openSet.get(i);
            }
        }

        openSet.remove(currentNode);
        closedSet.add(currentNode);

        if (currentNode.gridX == endNode.gridX && currentNode.gridY == endNode.gridY) {
            Node temp = currentNode;
            while (temp != null) {
                path.add(0, new PVector(temp.gridX * TILE_SIZE + TILE_SIZE/2 - worldOffsetX, 0, temp.gridY * TILE_SIZE + TILE_SIZE/2 - worldOffsetZ));
                temp = temp.parent;
            }
            return path;
        }

        float currHeight = getGridHeight(currentNode.gridX, currentNode.gridY);

        for (int x = -1; x <= 1; x++) {
            for (int y = -1; y <= 1; y++) {
                if (x == 0 && y == 0) continue;
                int checkX = currentNode.gridX + x;
                int checkY = currentNode.gridY + y;

                if (checkX > 0 && checkX < levelWidth - 1 && checkY > 0 && checkY < levelHeight - 1 && !listContains(closedSet, checkX, checkY)) {
                    
                    float checkHeight = getGridHeight(checkX, checkY);
                    if (abs(x) == 1 && abs(y) == 1) {
                        float h1 = getGridHeight(currentNode.gridX + x, currentNode.gridY);
                        float h2 = getGridHeight(currentNode.gridX, currentNode.gridY + y);
                        if (abs(currHeight - h1) > 45 || abs(currHeight - h2) > 45) {
                            continue; 
                        }
                    }
                    
                    if (abs(currHeight - checkHeight) <= 45) {
                        int moveCost = currentNode.gCost + getDistance(currentNode, new Node(checkX, checkY));
                        if (abs(currHeight - checkHeight) > 10) moveCost += 10; 

                        Node neighbor = findNodeInList(openSet, checkX, checkY);
                        if (neighbor == null || moveCost < neighbor.gCost) {
                            if (neighbor == null) {
                                neighbor = new Node(checkX, checkY);
                                neighbor.hCost = getDistance(neighbor, endNode);
                                openSet.add(neighbor);
                            }
                            neighbor.gCost = moveCost;
                            neighbor.parent = currentNode;
                        }
                    }
                }
            }
        }
    }
    return path;
}


boolean listContains(List<Node> list, int x, int y) {
    for (Node n : list) {
        if (n.gridX == x && n.gridY == y) return true;
    }
    return false;
}

Node findNodeInList(List<Node> list, int x, int y) {
    for (Node n : list) {
        if (n.gridX == x && n.gridY == y) return n;
    }
    return null;
}

int getDistance(Node a, Node b) {
    int dstX = abs(a.gridX - b.gridX);
    int dstY = abs(a.gridY - b.gridY);
    if (dstX > dstY) return 14 * dstY + 10 * (dstX - dstY);
    return 14 * dstX + 10 * (dstY - dstX);
}


void drawViewModel(float bobOffset) {
  camera();
  perspective();
  noLights();
  
  pushMatrix();
  translate(width/2, height/2);
  translate(width * 0.2, height * 0.25);
  translate(0, bobOffset * 0.2);
  translate(0, 0, 150);
  
  rotateY(HALF_PI);
  rotateX(0.2);
  rotateZ(-0.3);
  
  fill(45, 45, 50);
  noStroke();
  
  pushMatrix();
  scale(180, 50, 60);
  box(1);
  popMatrix();
  
  pushMatrix();
  translate(120, 0, 0);
  scale(90, 40, 40);
  box(1);
  popMatrix();
  
  pushMatrix();
  translate(0, -45, 0);
  scale(20, 25, 25);
  box(1);
  popMatrix();
  
  popMatrix();
}

void drawHUD() {
  hint(DISABLE_DEPTH_TEST);
  pushMatrix();
  camera(); 
  noLights(); 
  int paddingX = 20;
  int paddingY = 20;
  int barWidth = 200;
  int barHeight = 25;
  
  noStroke();
  fill(50, 0, 0, 200); 
  rect(paddingX, paddingY, barWidth, barHeight);
  
  float hpPct = constrain((float)player.health / 100.0, 0, 1);
  fill(255, 50, 50);
  rect(paddingX, paddingY, barWidth * hpPct, barHeight);
  
  fill(255);
  textAlign(LEFT, CENTER);
  textSize(16);
  text("Health: " + player.health, paddingX + 10, paddingY + barHeight/2);
  
  if (player.maxShield > 0) {
      fill(0, 0, 50, 200); 
      rect(paddingX, paddingY + barHeight + 5, barWidth, barHeight);
      
      float shieldPct = constrain((float)player.shield / player.maxShield, 0, 1);
      fill(50, 150, 255);
      rect(paddingX, paddingY + barHeight + 5, barWidth * shieldPct, barHeight);
      
      fill(255);
      text("Shield: " + (int)player.shield, paddingX + 10, paddingY + barHeight + 5 + barHeight/2);
  }
  fill(255);
  textAlign(RIGHT, TOP);
  textSize(24);
  text("Score: " + player.score, width - paddingX, paddingY);
  textSize(20);
  text("Wave: " + player.wave, width - paddingX, paddingY + 30);
  textAlign(RIGHT, BOTTOM);
  textSize(24);
  if (player.activeWeapon != null) {
      fill(0, 150);
      text("Weapon: " + player.activeWeapon.name, width - paddingX + 2, height - paddingY + 2);
      fill(255, 200, 0); 
      text("Weapon: " + player.activeWeapon.name, width - paddingX, height - paddingY);
  }
  if (showUnlockMessage) {
    long timeSinceUnlock = millis() - unlockMessageStartTime;
    if (timeSinceUnlock < 3000) { 
      float alpha = 255;
      if (timeSinceUnlock > 2000) {
          alpha = map(timeSinceUnlock, 2000, 3000, 255, 0);
      }
      
      textAlign(CENTER, CENTER);
      textSize(36);
      
      fill(0, alpha);
      text(unlockMessage, width/2 + 2, height/4 + 2);
      
      fill(100, 255, 100, alpha);
      text(unlockMessage, width/2, height/4);
    } else {
      showUnlockMessage = false;
    }
  }
  stroke(255, 150); 
  strokeWeight(2);
  line(width/2 - 10, height/2, width/2 + 10, height/2);
  line(width/2, height/2 - 10, width/2, height/2 + 10);
  popMatrix();
  hint(ENABLE_DEPTH_TEST);
  lights(); 
}

void drawEnvironment() {
  noStroke();
  fill(255); 
  float textureScale = 400; 
  float renderDist = 6000; 
  float chunkSize = 1000; 
  
  float startX = floor((player.pos.x - renderDist) / chunkSize) * chunkSize;
  float endX   = floor((player.pos.x + renderDist) / chunkSize) * chunkSize;
  float startZ = floor((player.pos.z - renderDist) / chunkSize) * chunkSize;
  float endZ   = floor((player.pos.z + renderDist) / chunkSize) * chunkSize;
  if (floorImg != null) {
    beginShape(QUADS);
    texture(floorImg);
    for (float x = startX; x <= endX; x += chunkSize) {
      for (float z = startZ; z <= endZ; z += chunkSize) {
        float u1 = (x / textureScale) * floorImg.width;
        float v1 = (z / textureScale) * floorImg.height;
        float u2 = ((x + chunkSize) / textureScale) * floorImg.width;
        float v2 = ((z + chunkSize) / textureScale) * floorImg.height;
        
        vertex(x, 20, z, u1, v1);
        vertex(x + chunkSize, 20, z, u2, v1);
        vertex(x + chunkSize, 20, z + chunkSize, u2, v2);
        vertex(x, 20, z + chunkSize, u1, v2);
      }
    }
    endShape();
  } else {
    pushMatrix();
    translate(player.pos.x, 0, player.pos.z);
    fill(40, 40, 45);
    float huge = 50000;
    beginShape(QUADS);
    vertex(-huge, 20, -huge); vertex(huge, 20, -huge);
    vertex(huge, 20, huge); vertex(-huge, 20, huge);
    endShape();
    popMatrix();
  }
  
  if (showGrid) {
    pushMatrix();
    float gridY = 19.8; 
    stroke(180, 180, 190);
    strokeWeight(1.5);
    
    float gridRange = 6000; 
    
    float gStartX = floor((player.pos.x - gridRange) / TILE_SIZE) * TILE_SIZE;
    float gEndX   = floor((player.pos.x + gridRange) / TILE_SIZE) * TILE_SIZE;
    float gStartZ = floor((player.pos.z - gridRange) / TILE_SIZE) * TILE_SIZE;
    float gEndZ   = floor((player.pos.z + gridRange) / TILE_SIZE) * TILE_SIZE;

    for (float x = gStartX; x <= gEndX; x += TILE_SIZE) {
      line(x, gridY, gStartZ, x, gridY, gEndZ);
    }
    for (float z = gStartZ; z <= gEndZ; z += TILE_SIZE) {
      line(gStartX, gridY, z, gEndX, gridY, z);
    }
    popMatrix();
  }
}

void mousePressed() {
  if (gameState == 0) {
    if (startButton.contains(mouseX, mouseY)) {
      resetGame();
      gameState = 1;
    }
  } else if (gameState == 2) {
    if (restartButton.contains(mouseX, mouseY)) {
      resetGame();
      gameState = 1;
    }
  } else if (gameState == 1) {
    if (!paused && !introSequence && !noclip) {
      player.keys[4] = true;
    }
  }
}

void mouseReleased() {
  if (gameState == 1 && !paused) {
    player.keys[4] = false;
  }
}

void keyPressed() {
  if (key == 'g' || key == 'G') {
    showGrid = !showGrid;
  }
  if (key == 'n' || key == 'N') {
    noclip = !noclip;
    println("Noclip: " + noclip);
  }
  if (gameState == 1 && !introSequence) {
    if (key == 'w' || key == 'W') player.keys[0] = true;
    if (key == 'a' || key == 'A') player.keys[1] = true;
    if (key == 's' || key == 'S') player.keys[2] = true;
    if (key == 'd' || key == 'D') player.keys[3] = true;
    if (key == 'p' || key == 'P') paused = !paused;
    if (key >= '1' && key <= '9') player.changeWeapon(key - '0');
    if (key == 'q' || key == 'Q') player.keys[6] = true;
    if (key == 'e' || key == 'E') player.keys[7] = true;
    if (key == ' ') player.keys[5] = true;
  }
}

void keyReleased() {
  if (gameState == 1) {
    if (key == 'w' || key == 'W') player.keys[0] = false;
    if (key == 'a' || key == 'A') player.keys[1] = false;
    if (key == 's' || key == 'S') player.keys[2] = false;
    if (key == 'd' || key == 'D') player.keys[3] = false;
    if (key == 'q' || key == 'Q') player.keys[6] = false;
    if (key == 'e' || key == 'E') player.keys[7] = false;
    if (key == ' ') player.keys[5] = false;
  }
}

void generateLevel() {
  pillars.clear(); mounds.clear(); walls.clear(); stairs.clear();
  levelGrid = new boolean[levelWidth][levelHeight];
  float worldOffsetX = (levelWidth / 2.0) * TILE_SIZE;
  float worldOffsetZ = (levelHeight / 2.0) * TILE_SIZE;
  for (int x = 0; x < levelWidth; x++) {
    for (int y = 0; y < levelHeight; y++) {
      if (random(1) < 0.4) levelGrid[x][y] = true; else levelGrid[x][y] = false; 
    }
  }
  for(int k=0; k<4; k++) {
    boolean[][] nextGrid = new boolean[levelWidth][levelHeight];
    for(int x=0; x<levelWidth; x++) {
      for(int y=0; y<levelHeight; y++) {
        int neighbors = 0;
        for(int i=-1; i<=1; i++) {
          for(int j=-1; j<=1; j++) {
            if(x+i>=0 && x+i<levelWidth && y+j>=0 && y+j<levelHeight) {
              if(levelGrid[x+i][y+j]) neighbors++;
            } else neighbors++; 
          }
        }
        if(neighbors > 4) nextGrid[x][y] = true; else nextGrid[x][y] = false;
      }
    }
    levelGrid = nextGrid;
  }
  for(int x=0; x<levelWidth-1; x++) {
    for(int y=0; y<levelHeight-1; y++) {
      boolean tl = levelGrid[x][y]; boolean tr = levelGrid[x+1][y];
      boolean bl = levelGrid[x][y+1]; boolean br = levelGrid[x+1][y+1];
      if (tl && br && !tr && !bl) levelGrid[x+1][y] = true; 
      if (!tl && !br && tr && bl) levelGrid[x][y] = true;   
    }
  }
  for(int x=levelWidth/2-3; x<=levelWidth/2+3; x++) {
    for(int y=levelHeight/2-3; y<=levelHeight/2+3; y++) {
      levelGrid[x][y] = false;
    }
  }
  for (int x = 0; x < levelWidth; x++) {
    for (int y = 0; y < levelHeight; y++) {
      if (x == 0 || x == levelWidth - 1 || y == 0 || y == levelHeight - 1) {
        float wx = x * TILE_SIZE + TILE_SIZE/2 - worldOffsetX;
        float wz = y * TILE_SIZE + TILE_SIZE/2 - worldOffsetZ;
        walls.add(new Wall(wx, wz)); levelGrid[x][y] = true;
      }
    }
  }
  int numBuildings = 6;
  for (int i = 0; i < numBuildings; i++) {
    int bw = (int)random(3, 6); int bh = (int)random(3, 6);
    int bx = (int)random(2, levelWidth - bw - 2); int by = (int)random(2, levelHeight - bh - 2);
    if (dist(bx, by, levelWidth/2, levelHeight/2) < 5) continue; 
    
    for (int x = bx; x < bx + bw; x++) {
      for (int y = by; y < by + bh; y++) {
        levelGrid[x][y] = true;
      }
    }
    
    int startSide = (int)random(4);
    for(int t=0; t<4; t++) {
        int side = (startSide + t) % 4;
        int sx = -1, sy = -1, dir = -1;
        
        if (side == 0) { sx = bx + bw/2; sy = by; dir = 2; } 
        else if (side == 1) { sx = bx + bw - 1; sy = by + bh/2; dir = 3; } 
        else if (side == 2) { sx = bx + bw/2; sy = by + bh - 1; dir = 0; } 
        else if (side == 3) { sx = bx; sy = by + bh/2; dir = 1; } 
        
        int fwdX = 0, fwdY = 0;
        if (dir == 0) fwdY = -1; else if (dir == 1) fwdX = 1; else if (dir == 2) fwdY = 1; else if (dir == 3) fwdX = -1;
        
        int latX = (dir == 0 || dir == 2) ? 1 : 0;
        int latY = (dir == 1 || dir == 3) ? 1 : 0;
        
        boolean canPlace = true;
        for (int w = -1; w <= 1; w++) {
            int bX = sx + latX * w;           int bY = sy + latY * w;            
            int rX = sx + latX * w + fwdX;    int rY = sy + latY * w + fwdY;     
            int fX = sx + latX * w + fwdX*2;  int fY = sy + latY * w + fwdY*2; 
            
            if (bX <= 0 || bX >= levelWidth-1 || bY <= 0 || bY >= levelHeight-1 ||
                rX <= 0 || rX >= levelWidth-1 || rY <= 0 || rY >= levelHeight-1 ||
                fX <= 0 || fX >= levelWidth-1 || fY <= 0 || fY >= levelHeight-1) {
                canPlace = false; break;
            }
            if (levelGrid[rX][rY] || levelGrid[fX][fY]) { canPlace = false; break; }
        }

        if (canPlace) {
            float centerTx = (sx + fwdX) * TILE_SIZE + TILE_SIZE/2 - worldOffsetX;
            float centerTz = (sy + fwdY) * TILE_SIZE + TILE_SIZE/2 - worldOffsetZ;
            boolean overlap = false;
            for(Stair s : stairs) if(dist(s.pos.x, s.pos.z, centerTx, centerTz) < TILE_SIZE * 4) overlap = true;

            if(!overlap) {
                for (int w = -1; w <= 1; w++) {
                    levelGrid[sx + latX * w][sy + latY * w] = true;
                    levelGrid[sx + fwdX + latX * w][sy + fwdY + latY * w] = false;
                    levelGrid[sx + fwdX*2 + latX * w][sy + fwdY*2 + latY * w] = false;
                }
                stairs.add(new Stair(centerTx, centerTz, dir));
                break; 
            }
        }
    }
  }
  for (int i = 0; i < 3; i++) {
    int attempts = 0;
    while(attempts < 50) {
      int mx = (int)random(2, levelWidth - 3); int mz = (int)random(2, levelHeight - 3);
      boolean clear = true;
      for (int x = -2; x <= 2; x++) {
        for (int z = -2; z <= 2; z++) {
          if (levelGrid[mx+x][mz+z]) { clear = false; break; }
        } if(!clear) break;
      }
      if(clear) {
         mounds.add(new Mound(mx * TILE_SIZE - worldOffsetX + TILE_SIZE/2, mz * TILE_SIZE - worldOffsetZ + TILE_SIZE/2));
         levelGrid[mx][mz] = true; break;
      }
      attempts++;
    }
  }
  boolean[][] visitedPillars = new boolean[levelWidth][levelHeight];
  for (int x = 1; x < levelWidth - 1; x++) {
      for (int y = 1; y < levelHeight - 1; y++) {
          if (levelGrid[x][y] && !visitedPillars[x][y]) {
              boolean isMound = false;
              float wx = x * TILE_SIZE + TILE_SIZE/2 - worldOffsetX;
              float wz = y * TILE_SIZE + TILE_SIZE/2 - worldOffsetZ;
              for (Mound m : mounds) if (dist(wx, wz, m.pos.x, m.pos.z) < TILE_SIZE) isMound = true;
              if (isMound) { visitedPillars[x][y] = true; continue; }

              ArrayList<PVector> cluster = new ArrayList<PVector>();
              ArrayList<PVector> queue = new ArrayList<PVector>();
              queue.add(new PVector(x, y));
              visitedPillars[x][y] = true;
              boolean hasStair = false;
              int head = 0;
              
              while (head < queue.size()) {
                  PVector curr = queue.get(head++);
                  cluster.add(curr);
                  for (int i = 0; i < 4; i++) {
                      int nx = (int)curr.x + (i==0?1:(i==1?-1:0));
                      int ny = (int)curr.y + (i==2?1:(i==3?-1:0));
                      if (nx>0 && nx<levelWidth-1 && ny>0 && ny<levelHeight-1) {
                          for(Stair s : stairs) if(dist(s.pos.x, s.pos.z, nx * TILE_SIZE + TILE_SIZE/2 - worldOffsetX, ny * TILE_SIZE + TILE_SIZE/2 - worldOffsetZ) < TILE_SIZE*3) hasStair = true;
                          if (levelGrid[nx][ny] && !visitedPillars[nx][ny]) {
                              visitedPillars[nx][ny] = true; queue.add(new PVector(nx, ny));
                          }
                      }
                  }
              }

              if (!hasStair) {
                  boolean stairPlaced = false;
                  for (PVector n : cluster) {
                      if (stairPlaced) break;
                      for (int i = 0; i < 4; i++) {
                          int nx = (int)n.x; int ny = (int)n.y;
                          
                          int dir = -1; int fwdX = 0, fwdY = 0;
                          if (i==0) { dir = 3; fwdX = 1; } 
                          else if (i==1) { dir = 1; fwdX = -1; } 
                          else if (i==2) { dir = 0; fwdY = 1; } 
                          else if (i==3) { dir = 2; fwdY = -1; }
                          
                          int latX = (dir == 0 || dir == 2) ? 1 : 0;
                          int latY = (dir == 1 || dir == 3) ? 1 : 0;
                          
                          boolean canPlace = true;
                          for (int w = -1; w <= 1; w++) {
                              int bX = nx + latX * w;           int bY = ny + latY * w;             
                              int rX = nx + latX * w + fwdX;    int rY = ny + latY * w + fwdY;      
                              int fX = nx + latX * w + fwdX*2;  int fY = ny + latY * w + fwdY*2;    
                              
                              if (bX <= 0 || bX >= levelWidth-1 || bY <= 0 || bY >= levelHeight-1 ||
                                  rX <= 0 || rX >= levelWidth-1 || rY <= 0 || rY >= levelHeight-1 ||
                                  fX <= 0 || fX >= levelWidth-1 || fY <= 0 || fY >= levelHeight-1) {
                                  canPlace = false; break;
                              }
                              if (levelGrid[rX][rY] || levelGrid[fX][fY]) { canPlace = false; break; }
                          }
                          
                          if (canPlace) {
                              float centerTx = (nx + fwdX) * TILE_SIZE + TILE_SIZE/2 - worldOffsetX;
                              float centerTz = (ny + fwdY) * TILE_SIZE + TILE_SIZE/2 - worldOffsetZ;
                              for (int w = -1; w <= 1; w++) {
                                  levelGrid[nx + latX * w][ny + latY * w] = true;
                                  levelGrid[nx + fwdX + latX * w][ny + fwdY + latY * w] = false;
                                  levelGrid[nx + fwdX*2 + latX * w][ny + fwdY*2 + latY * w] = false;
                                  visitedPillars[nx + latX * w][ny + latY * w] = true;
                              }
                              stairs.add(new Stair(centerTx, centerTz, dir));
                              stairPlaced = true; break;
                          }
                      }
                  }
              }
          }
      }
  }
  boolean[][] visited = new boolean[levelWidth][levelHeight];
  ArrayList<PVector> queue = new ArrayList<PVector>();
  queue.add(new PVector(levelWidth/2, levelHeight/2));
  visited[levelWidth/2][levelHeight/2] = true;
  
  int head = 0;
  while(head < queue.size()){
    PVector curr = queue.get(head++);
    int cx = (int)curr.x; int cy = (int)curr.y;
    int[] dx = {0, 0, 1, -1}; int[] dy = {1, -1, 0, 0};
    for(int i=0; i<4; i++) {
      int nx = cx + dx[i]; int ny = cy + dy[i];
      if(nx>=0 && nx<levelWidth && ny>=0 && ny<levelHeight) {
        if(!visited[nx][ny] && !levelGrid[nx][ny]) {
          visited[nx][ny] = true; queue.add(new PVector(nx, ny));
        }
      }
    }
  }
  
  for(int x=0; x<levelWidth; x++) {
    for(int y=0; y<levelHeight; y++) {
      if(!levelGrid[x][y] && !visited[x][y]) {
        levelGrid[x][y] = true; 
      }
      if (levelGrid[x][y]) {
        boolean isWall = false;
        for (Wall w : walls) if (dist(x * TILE_SIZE + TILE_SIZE/2 - worldOffsetX, y * TILE_SIZE + TILE_SIZE/2 - worldOffsetZ, w.pos.x, w.pos.z) < 10) isWall = true;
        if (!isWall) {
           pillars.add(new Pillar(x * TILE_SIZE + TILE_SIZE/2 - worldOffsetX, y * TILE_SIZE + TILE_SIZE/2 - worldOffsetZ));
        }
      }
    }
  }
  heightGrid = new float[levelWidth][levelHeight];
  for(int x=0; x<levelWidth; x++) {
      for(int y=0; y<levelHeight; y++) {
          float wx = x * TILE_SIZE + TILE_SIZE/2 - worldOffsetX;
          float wz = y * TILE_SIZE + TILE_SIZE/2 - worldOffsetZ;
          heightGrid[x][y] = getHeightAt(wx, wz);
      }
  }
}





PImage getWeaponImage(Weapon weapon) {
  if (weapon == null) return null;
  switch (weapon.name) {
    case "Pistol": return pistolImg;
    case "Shotgun": return shotgunImg;
    case "Super Shotgun": return superShotgunImg;
    case "Burst Rifle": return burstRifleImg;
    case "Minigun": return minigunImg;
    default: return null;
  }
}

void enemyKilled(Enemy enemy) {
  if (random(1) < 0.2) {
    medkits.add(new Medkit(enemy.x, enemy.y, (int) random(15, 30)));
  }
  enemies.remove(enemy);
}

void displayUnlockMessage() {
    if (showUnlockMessage) {
        fill(38, 181, 76);
        textSize(24);
        textAlign(CENTER);
        text(unlockMessage, width / 2, height / 4);
        if (millis() - unlockMessageStartTime > 2500) {
            showUnlockMessage = false;
        }
    }
}

//sorry simon, did not use this
void handleSimUIEvent(SimUIEvent uied)
{
}

float getGridHeight(int gridX, int gridY) {
  if (gridX >= 0 && gridX < levelWidth && gridY >= 0 && gridY < levelHeight) {
      return heightGrid[gridX][gridY];
  }
  return 20;
}
