class WaveManager {
  int currentWave = 0;
  int enemiesRemainingToSpawn = 0;
  int spawnRate = 60; 
  int spawnCooldown = 0;
  int waveCooldown = 0;
  boolean waveInProgress = false;
  
  WaveManager() {
    waveCooldown = 300; 
  }
  
  void update() {
    if (!waveInProgress) {
      waveCooldown--;
      if (waveCooldown <= 0) {
        startNextWave();
      }
      return;
    }
    
    if (enemiesRemainingToSpawn > 0) {
      spawnCooldown--;
      if (spawnCooldown <= 0) {
        spawnEnemy();
        enemiesRemainingToSpawn--;
        spawnCooldown = max(10, 60 - (currentWave * 2)); 
      }
    } else {
      if (enemies.size() == 0) {
        waveCompleted();
      }
    }
  }
  
  void startNextWave() {
    currentWave++;
    player.wave = currentWave;
    enemiesRemainingToSpawn = 3 + (currentWave * 2);
    
    if (currentWave % 3 == 0) {
        enemiesRemainingToSpawn++; 
        if(bossSpawnSound != null) bossSpawnSound.play();
    }
    
    waveInProgress = true;
  }
  
  void waveCompleted() {
    waveInProgress = false;
    waveCooldown = 300; 
    if (player.health < 100) player.health += 10;
  }
  
  void spawnEnemy() {
    float worldOffsetX = (levelWidth / 2.0) * TILE_SIZE;
    float worldOffsetZ = (levelHeight / 2.0) * TILE_SIZE;
    if (currentWave % 3 == 0 && enemiesRemainingToSpawn == 1) {
       int bx = (int)random(1, levelWidth-1);
       int by = (int)random(1, levelHeight-1);
       int attempts = 0;
       
       while (levelGrid[bx][by] == true && attempts < 100) {
         bx = (int)random(1, levelWidth-1);
         by = (int)random(1, levelHeight-1);
         attempts++;
       }
       if (attempts >= 100) { bx = levelWidth/2; by = levelHeight/2; }
       
       float bossX = bx * TILE_SIZE + TILE_SIZE / 2 - worldOffsetX;
       float bossY = by * TILE_SIZE + TILE_SIZE / 2 - worldOffsetZ;
       enemies.add(new Boss(bossX, bossY));
       return; 
    }
    int spawnX, spawnZ;
    int attempts = 0;
    do {
      spawnX = (int)random(1, levelWidth-1);
      spawnZ = (int)random(1, levelHeight-1);
      attempts++;
      if (attempts > 100) break; 
    } while (levelGrid[spawnX][spawnZ] == true);
    
    if (attempts > 100) { spawnX = levelWidth/2; spawnZ = levelHeight/2; }
    
    float ex = spawnX * TILE_SIZE + TILE_SIZE / 2 - worldOffsetX;
    float ey = spawnZ * TILE_SIZE + TILE_SIZE / 2 - worldOffsetZ;
    float r = random(1);
    float tankChance = map(currentWave, 1, 20, 0.0, 0.25);    
    float shooterChance = map(currentWave, 1, 20, 0.1, 0.35);  
    float bloodmancerChance = 0;

    if (currentWave >= 3) {
       bloodmancerChance = map(currentWave, 3, 20, 0.05, 0.20);
    }
    
    Enemy newEnemy;
    
    if (r < tankChance) {
        newEnemy = new Tank(ex, ey);
    } 
    else if (r < tankChance + shooterChance) {
        newEnemy = new EnemyShooter(ex, ey, enemyShooterModel);
    } 
    else if (r < tankChance + shooterChance + bloodmancerChance) {
        newEnemy = new EnemyBloodmancer(ex, ey);
    } 
    else {
        newEnemy = new Enemy(ex, ey);
    }
    
    newEnemy.y_pos = getHeightAt(ex, ey);
    enemies.add(newEnemy);
  }
}
