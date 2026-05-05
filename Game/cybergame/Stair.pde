class Stair {
  PVector pos;
  float size;
  int direction; 
  float topY = -60; 
  float floorY = 20; 
  
  Stair(float x, float z, int dir) {
    this.pos = new PVector(x, 0, z);
    this.size = TILE_SIZE;
    this.direction = dir;
  }
  
  void draw() {
    pushMatrix();
    translate(pos.x, 0, pos.z);
    noStroke();
    fill(70, 70, 80); 
    float halfX = (direction == 1 || direction == 3) ? size / 2.0 : (size * 3) / 2.0;
    float halfZ = (direction == 0 || direction == 2) ? size / 2.0 : (size * 3) / 2.0;
    float h_nw = floorY, h_ne = floorY, h_sw = floorY, h_se = floorY;
    
    if (direction == 0) { h_nw = topY; h_ne = topY; } 
    else if (direction == 1) { h_ne = topY; h_se = topY; } 
    else if (direction == 2) { h_sw = topY; h_se = topY; } 
    else if (direction == 3) { h_nw = topY; h_sw = topY; }
    
    beginShape(QUADS);
    vertex(-halfX, h_nw, -halfZ); vertex(halfX, h_ne, -halfZ); 
    vertex(halfX, h_se, halfZ); vertex(-halfX, h_sw, halfZ);
    vertex(halfX, h_ne, -halfZ); vertex(-halfX, h_nw, -halfZ); vertex(-halfX, floorY, -halfZ); vertex(halfX, floorY, -halfZ);
    vertex(halfX, h_se, halfZ); vertex(halfX, h_ne, -halfZ); vertex(halfX, floorY, -halfZ); vertex(halfX, floorY, halfZ);
    vertex(-halfX, h_sw, halfZ); vertex(halfX, h_se, halfZ); vertex(halfX, floorY, halfZ); vertex(-halfX, floorY, halfZ);
    vertex(-halfX, h_nw, -halfZ); vertex(-halfX, h_sw, halfZ); vertex(-halfX, floorY, halfZ); vertex(-halfX, floorY, -halfZ); 
    endShape();
    
    popMatrix();
  }
  
  float getLocalHeight(float dx, float dz) {
     float halfL = size / 2.0; 
     float mainProg = 0;
     
     if (direction == 0) mainProg = map(dz, halfL, -halfL, 0, 1);
     else if (direction == 1) mainProg = map(dx, -halfL, halfL, 0, 1);
     else if (direction == 2) mainProg = map(dz, -halfL, halfL, 0, 1);
     else if (direction == 3) mainProg = map(dx, halfL, -halfL, 0, 1);
     
     mainProg = constrain(mainProg, 0, 1);
     return lerp(floorY, topY, mainProg);
  }

  float getHeightAt(float x, float z) {
     float dx = x - pos.x;
     float dz = z - pos.z;
     float halfX = (direction == 1 || direction == 3) ? size / 2.0 : (size * 3) / 2.0;
     float halfZ = (direction == 0 || direction == 2) ? size / 2.0 : (size * 3) / 2.0;
     
     if (abs(dx) <= halfX && abs(dz) <= halfZ) {
         return getLocalHeight(dx, dz);
     }
     return -9999;
  }
}
