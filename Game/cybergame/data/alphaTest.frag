// File: alphaTest.frag

#ifdef GL_ES
precision mediump float;
#endif

uniform sampler2D texture;

varying vec4 vertColor;
varying vec2 vertTexCoord;

void main() {
  // Get the color of the pixel from the sprite's texture
  vec4 texColor = texture2D(texture, vertTexCoord);
  
  // If the pixel's alpha (transparency) is less than 0.5...
  if (texColor.a < 0.5) {
    // ...throw the pixel away and do not draw it.
    discard;
  }
  
  // Otherwise, draw the pixel as normal.
  gl_FragColor = texColor * vertColor;
}