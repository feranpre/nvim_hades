// Módulos de BangleApps para que require("Layout"), require("locale")... tengan
// autocompletado también en JavaScript. Los tipos salen de types/*.d.ts.
declare module "Layout" {
  const m: typeof Layout.Layout;
  export = m;
}
declare module "ClockFace" {
  const m: typeof ClockFace_.ClockFace;
  export = m;
}
declare module "clock_info" {
  const m: typeof ClockInfo;
  export = m;
}
declare module "locale" {
  const m: Locale.Locale;
  export = m;
}
declare module "sched" {
  const m: typeof Sched;
  export = m;
}
declare module "exstats" {
  const m: typeof ExStats;
  export = m;
}
declare module "time_utils" {
  const m: typeof TimeUtils;
  export = m;
}
declare module "textinput" {
  const m: typeof TextInput;
  export = m;
}
declare module "messages" {
  const m: typeof Messages;
  export = m;
}

// Los demás (fuentes, widget_utils...) existen, pero sin tipos
declare module "*";
