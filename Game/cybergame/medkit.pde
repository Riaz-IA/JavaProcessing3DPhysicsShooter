class Medkit {
  float x, y;
  int healValue;
  float size = 25;

  Medkit(float x, float y, int healValue) {
    this.x = x;
    this.y = y;
    this.healValue = healValue;
  }

  void display3D() {
    pushMatrix();
    translate(x, -size/2, y);
    float angleToPlayer = atan2(player.pos.z - y, player.pos.x - x);
    rotateY(-angleToPlayer + HALF_PI);
    noTexture();
    noStroke();
    fill(0, 255, 0);
    beginShape(QUADS);
    vertex(-size/2, -size, 0);
    vertex(size/2, -size, 0);
    vertex(size/2, 0, 0);
    vertex(-size/2, 0, 0);
    endShape();
    
    fill(255);
    rect(-size/6, -size*0.75, size/3, size/2);
    rect(-size/2, -size*0.55, size, size/6);

    popMatrix();
  }

  boolean collidesWith(Player player) {
    return dist(this.x, this.y, player.pos.x, player.pos.z) < (player.size/2 + this.size/2);
  }
}
