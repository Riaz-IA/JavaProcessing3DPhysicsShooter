class Ramp {
  PVector pos;
  float size;
  float height = 100;
  int direction;

  Ramp(float x, float z, int dir) {
    this.pos = new PVector(x, 0, z);
    this.size = TILE_SIZE;
    this.direction = dir;
  }

  void draw() {
    pushMatrix();
    translate(pos.x, -height/2, pos.z);
    if (direction == 0) rotateX(radians(-45));
    if (direction == 1) rotateX(radians(45));
    if (direction == 2) rotateZ(radians(45));
    if (direction == 3) rotateZ(radians(-45));

    noStroke();
    fill(55, 55, 65);
    box(size, size * 1.415, size);
    popMatrix();
  }
  
  float getHeightAt(float x, float z) {
    if (abs(x - pos.x) < size/2 && abs(z - pos.z) < size/2) {
      if (direction == 0) return map(z, pos.z - size/2, pos.z + size/2, -height, 0);
      if (direction == 1) return map(z, pos.z + size/2, pos.z - size/2, -height, 0);
      if (direction == 2) return map(x, pos.x - size/2, pos.x + size/2, -height, 0);
      if (direction == 3) return map(x, pos.x + size/2, pos.x - size/2, -height, 0);
    }
    return -9999;
  }
}
