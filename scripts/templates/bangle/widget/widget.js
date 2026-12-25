// __NOMBRE__
(() => {
  WIDGETS["__ID__"] = {
    area: "tr", // tl, tr, bl o br: arriba / abajo, izquierda / derecha
    width: 28,
    draw: function () {
      g.reset().clearRect(this.x, this.y, this.x + this.width - 1, this.y + 23);
      g.setFont("6x8:2").setFontAlign(0, 0);
      g.drawString(E.getBattery(), this.x + this.width / 2, this.y + 12);
    },
  };

  // Redibujar solo cuando cambia algo gasta mucha menos batería
  Bangle.on("charging", () => WIDGETS["__ID__"].draw());
})();
