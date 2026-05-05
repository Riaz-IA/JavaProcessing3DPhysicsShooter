class Mound {
  PVector pos;
  float size;
  float topY = -60; 
  float floorY = 20; 
  float moundHeight = floorY - topY;

  Mound(float x, float z) {
    this.pos = new PVector(x, 0, z);
    this.size = TILE_SIZE * 3;
  }
  
  void draw() {
    pushMatrix();
    translate(pos.x, 0, pos.z);
    noStroke();
    fill(50, 100, 200);

    float half_tile = TILE_SIZE / 2;
    float outer_edge = TILE_SIZE * 1.5;
    PVector p_top_fl = new PVector(-half_tile, topY, -half_tile);
    PVector p_top_fr = new PVector( half_tile, topY, -half_tile);
    PVector p_top_bl = new PVector(-half_tile, topY,  half_tile);
    PVector p_top_br = new PVector( half_tile, topY,  half_tile);

    PVector p_gnd_fl = new PVector(-outer_edge, floorY, -outer_edge);
    PVector p_gnd_fr = new PVector( outer_edge, floorY, -outer_edge);
    PVector p_gnd_bl = new PVector(-outer_edge, floorY,  outer_edge);
    PVector p_gnd_br = new PVector( outer_edge, floorY,  outer_edge);

    beginShape(QUADS);
    vertex(p_top_fl.x, p_top_fl.y, p_top_fl.z);
    vertex(p_top_fr.x, p_top_fr.y, p_top_fr.z);
    vertex(p_top_br.x, p_top_br.y, p_top_br.z);
    vertex(p_top_bl.x, p_top_bl.y, p_top_bl.z);
    vertex(p_top_bl.x, p_top_bl.y, p_top_bl.z); vertex(p_top_br.x, p_top_br.y, p_top_br.z); vertex(p_gnd_br.x, p_gnd_br.y, p_gnd_br.z); vertex(p_gnd_bl.x, p_gnd_bl.y, p_gnd_bl.z);
    vertex(p_top_br.x, p_top_br.y, p_top_br.z); vertex(p_top_fr.x, p_top_fr.y, p_top_fr.z); vertex(p_gnd_fr.x, p_gnd_fr.y, p_gnd_fr.z); vertex(p_gnd_br.x, p_gnd_br.y, p_gnd_br.z);
    vertex(p_top_fr.x, p_top_fr.y, p_top_fr.z); vertex(p_top_fl.x, p_top_fl.y, p_top_fl.z); vertex(p_gnd_fl.x, p_gnd_fl.y, p_gnd_fl.z); vertex(p_gnd_fr.x, p_gnd_fr.y, p_gnd_fr.z);
    vertex(p_top_fl.x, p_top_fl.y, p_top_fl.z); vertex(p_top_bl.x, p_top_bl.y, p_top_bl.z); vertex(p_gnd_bl.x, p_gnd_bl.y, p_gnd_bl.z); vertex(p_gnd_fl.x, p_gnd_fl.y, p_gnd_fl.z);
    endShape();
    pushMatrix();
    translate(0, -20, 0);
    fill(50, 100, 200);
    box(TILE_SIZE, 80, TILE_SIZE);
    popMatrix();
    
    popMatrix();
  }
  
  float getHeightAt(float x, float z) {
    float distFromCenterX = abs(x - pos.x);
    float distFromCenterZ = abs(z - pos.z);
    float half_tile = TILE_SIZE / 2;
    float outer_edge = TILE_SIZE * 1.5;

    if (distFromCenterX < outer_edge && distFromCenterZ < outer_edge) {
      if (distFromCenterX < half_tile && distFromCenterZ < half_tile) {
        return topY;
      }
      float max_dist = max(distFromCenterX, distFromCenterZ);
      return map(max_dist, half_tile, outer_edge, topY, floorY);
    }
    return -9999;
  }
}
