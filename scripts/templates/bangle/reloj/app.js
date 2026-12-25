// __NOMBRE__
{
  let drawTimeout;

  const draw = function () {
    const r = Bangle.appRect;
    const x = r.x + r.w / 2;
    const y = r.y + r.h / 2;
    const now = new Date();

    g.reset().clearRect(r).setFontAlign(0, 0);
    g.setFont("Vector", 56).drawString(
      require("locale").time(now, 1),
      x,
      y - 10,
    );
    g.setFont("6x8:2").drawString(require("locale").date(now, 1), x, y + 36);

    // Volver a dibujar al empezar el minuto siguiente
    if (drawTimeout) clearTimeout(drawTimeout);
    drawTimeout = setTimeout(draw, 60000 - (Date.now() % 60000));
  };

  g.clear();

  // "clock": el botón abre el menú de aplicaciones
  Bangle.setUI({
    mode: "clock",
    remove: function () {
      // Al salir hay que soltar todo lo que siga en marcha
      if (drawTimeout) clearTimeout(drawTimeout);
      drawTimeout = undefined;
    },
  });

  Bangle.loadWidgets();
  draw();
  setTimeout(Bangle.drawWidgets, 0);
}
