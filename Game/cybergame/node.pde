// Represents one tile in our level grid for the A* pathfinding algorithm.
class Node {
  int gridX, gridY;
  Node parent;
  int gCost; // Distance from starting node
  int hCost; // Heuristic distance to end node
  
  Node(int gridX, int gridY) {
    this.gridX = gridX;
    this.gridY = gridY;
  }
  
  // The fCost is the sum of gCost and hCost, representing the total cost of this node
  int fCost() {
    return gCost + hCost;
  }
}
