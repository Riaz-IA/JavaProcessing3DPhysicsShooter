class Wall {
  PVector pos;
  float size;
  float h = 3000;
  
  Wall(float x, float z) {
    this.pos = new PVector(x, 0, z);
    this.size = TILE_SIZE;
  }
  
  void draw() {
    pushMatrix();
    // Centre it higher so it doesn't clip through the bottom too much
    // but reaches way up into the sky
    translate(pos.x, -h/2 + 20, pos.z); 
    noStroke();
    fill(30, 30, 40); 
    box(size, h, size);
    popMatrix();
  }
}
