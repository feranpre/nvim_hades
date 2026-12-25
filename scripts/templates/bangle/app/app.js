// __NOMBRE__

let n = 0;

function draw() {
  // Bangle.appRect: la pantalla (176x176) sin la barra de widgets
  const r = Bangle.appRect;
  g.reset().clearRect(r);
  g.setFontAlign(0, 0); // centrado
  g.setFont("Vector", 60).drawString(String(n), r.x + r.w / 2, r.y + r.h / 2);
  g.setFont("6x8:2").drawString("Desliza", r.x + r.w / 2, r.y2 - 16);
}

g.clear();
Bangle.loadWidgets();
Bangle.drawWidgets();

// Deslizar arriba / abajo cambia el número; tocar lo pone a cero.
// El botón sale al reloj.
Bangle.setUI(
  {
    mode: "updown",
    back: load,
  },
  (dir) => {
    n = dir ? n - dir : 0;
    draw();
  },
);

draw();
