#!/bin/bash
# Giant cursor overlay for macOS.
# Run with:  bash giantcursor.command
#
# HOW TO STOP IT:
#   - If this Terminal is visible: press  Ctrl-C  (or just close the window)
#   - If Terminal is hidden: press  Cmd-Tab  to Terminal, then  Cmd-Q
#   The real cursor comes back the moment it quits.
#
# Draws a huge arrow that follows the mouse and hides the real cursor.
# Changes nothing permanent, needs no permissions.

TMP="$(mktemp -t giantcursor).js"
cat > "$TMP" <<'JS'
ObjC.import('Cocoa');
ObjC.import('CoreGraphics');
var app = $.NSApplication.sharedApplication;
app.setActivationPolicy(1); // no dock icon

var SCALE = 50; // bigger number = bigger cursor. Go wild.

// --- Tell the window server we may hide the cursor from the background ---
// (without this, CGDisplayHideCursor only works while we're the active app)
function mainConn() {
  try { ObjC.bindFunction('CGSMainConnectionID', ['int', []]); return $.CGSMainConnectionID(); } catch (e) {}
  try { ObjC.bindFunction('_CGSDefaultConnection', ['int', []]); return $._CGSDefaultConnection(); } catch (e) {}
  return 0;
}
try {
  ObjC.bindFunction('CGSSetConnectionProperty', ['int', ['int', 'int', 'id', 'id']]);
  var cid = mainConn();
  $.CGSSetConnectionProperty(cid, cid, $('SetsCursorInBackground'), $(true));
} catch (e) {}

// Build a big version of the system arrow cursor
var base = $.NSCursor.arrowCursor.image;
var size = $.NSMakeSize(base.size.width * SCALE, base.size.height * SCALE);
var big = $.NSImage.alloc.initWithSize(size);
big.lockFocus;
base.drawInRectFromRectOperationFraction(
  $.NSMakeRect(0, 0, size.width, size.height), $.NSZeroRect, 2, 1.0);
big.unlockFocus;

// Full-screen see-through, click-through window on top of everything
var scr = $.NSScreen.mainScreen.frame;
var win = $.NSWindow.alloc.initWithContentRectStyleMaskBackingDefer(scr, 0, 2, false);
win.setOpaque(false);
win.backgroundColor = $.NSColor.clearColor;
win.ignoresMouseEvents = true;
win.level = 1000;
win.collectionBehavior = (1 << 0) | (1 << 8); // all spaces + over fullscreen apps

var iv = $.NSImageView.alloc.initWithFrame($.NSMakeRect(0, 0, size.width, size.height));
iv.image = big;
iv.imageScaling = 0;
win.contentView.addSubview(iv);
win.orderFrontRegardless;

var mainDisplay = $.CGMainDisplayID();
$.CGDisplayHideCursor(mainDisplay);

// Follow the mouse, and keep the real cursor hidden
ObjC.registerSubclass({
  name: 'Ticker',
  methods: {
    'tick:': { types: ['void', ['id']], implementation: function (t) {
      $.CGDisplayHideCursor(mainDisplay);
      var p = $.NSEvent.mouseLocation;
      iv.setFrameOrigin($.NSMakePoint(p.x, p.y - size.height));
    }}
  }
});
var ticker = $.Ticker.alloc.init;
$.NSTimer.scheduledTimerWithTimeIntervalTargetSelectorUserInfoRepeats(0.016, ticker, 'tick:', null, true);

app.run;
JS
osascript -l JavaScript "$TMP"
rm -f "$TMP"
