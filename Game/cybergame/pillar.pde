class Pillar {
  PVector pos;
  float size;
  
  Pillar(float x, float z) {
    this.pos = new PVector(x, 0, z);
    this.size = TILE_SIZE;
  }
  
  void draw() {
    pushMatrix();
    translate(pos.x, -20, pos.z); 
    noStroke();
    fill(0, 150, 100); 
    box(size, 80, size); 
    popMatrix();
  }
}
