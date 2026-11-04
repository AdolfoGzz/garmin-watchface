import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Colors, fonts and the background shared by every part of the face. Fonts
// are loaded once; the accent color is re-read whenever settings change.
module Theme {

    const DEFAULT_ACCENT = 0xFF7A00;
    const LABEL = 0xA0A0A0;
    const DIM = 0x777777;
    const SUN = 0xFFC233;
    const MOON = 0xD8D8E0;
    const BATTERY_LOW = 0xFF3B30;

    // Background: a radial gradient from glowCenter at the middle to black at
    // the edge. The screen shows 5 bits of red and blue and 6 of green, so a
    // dark gradient only gets a few distinct colors and would show rings;
    // instead it's drawn as thin circles, each dithered between the two
    // nearest colors the screen can show.
    const RING = 1;
    // Dither thresholds (percent) for consecutive circles.
    const DITHER = [6, 56, 31, 81, 18, 68, 43, 93];
    // Brightness of the gradient's center, in percent of the accent color.
    const ACCENT_GLOW = 24;

    var accent as Number = DEFAULT_ACCENT;
    var glowCenter as Number = 0;

    // The gradient takes about 590 ms to draw on the watch, so it's drawn once
    // into this image and copied to the screen after that. Null until drawn
    // and after the accent color changes; the watch can also discard it to
    // free memory.
    var _background as Graphics.BufferedBitmapReference? = null;
    // Set when the image couldn't be created: draw directly instead.
    var _backgroundFailed as Boolean = false;

    // Time digits: Kosugi (tall, narrow). Labels: Roboto Condensed.
    var timeFont as Graphics.VectorFont or Graphics.FontDefinition = Graphics.FONT_NUMBER_THAI_HOT;
    var largeFont as Graphics.VectorFont or Graphics.FontDefinition = Graphics.FONT_MEDIUM;
    var labelFont as Graphics.VectorFont or Graphics.FontDefinition = Graphics.FONT_SMALL;
    var smallFont as Graphics.VectorFont or Graphics.FontDefinition = Graphics.FONT_TINY;
    var italicFont as Graphics.VectorFont or Graphics.FontDefinition = Graphics.FONT_SMALL;
    var smallItalicFont as Graphics.VectorFont or Graphics.FontDefinition = Graphics.FONT_TINY;

    function loadFonts() as Void {
        timeFont = vector("KosugiRegular", 200, Graphics.FONT_NUMBER_THAI_HOT);
        largeFont = vector("RobotoCondensedRegular", 44, Graphics.FONT_MEDIUM);
        labelFont = vector("RobotoCondensedRegular", 40, Graphics.FONT_SMALL);
        smallFont = vector("RobotoCondensedRegular", 30, Graphics.FONT_TINY);
        italicFont = vector("RobotoItalic", 38, Graphics.FONT_SMALL);
        smallItalicFont = vector("RobotoItalic", 28, Graphics.FONT_TINY);
    }

    function loadSettings() as Void {
        var value = Application.Properties.getValue("AccentColor");
        accent = (value instanceof Number) ? value : DEFAULT_ACCENT;
        glowCenter = scale(accent, ACCENT_GLOW, 100);
        _background = null;
        _backgroundFailed = false;
    }

    // Copies the saved gradient to the screen, or draws it directly if it
    // can't be saved.
    function drawBackground(dc as Dc, cx as Number, cy as Number, radius as Number) as Void {
        var saved = savedBackground(dc, cx, cy, radius);
        if (saved != null) {
            dc.drawBitmap(0, 0, saved);
        } else {
            paintBackground(dc, cx, cy, radius);
        }
    }

    // The saved gradient, drawing it first if it isn't available.
    function savedBackground(dc as Dc, cx as Number, cy as Number, radius as Number) as Graphics.BufferedBitmap? {
        if (_backgroundFailed) {
            return null;
        }
        var reference = _background;
        if (reference != null) {
            var existing = reference.get();
            if (existing != null) {
                return existing as Graphics.BufferedBitmap;
            }
        }
        try {
            reference = Graphics.createBufferedBitmap({:width => dc.getWidth(), :height => dc.getHeight()});
            var bitmap = reference.get() as Graphics.BufferedBitmap?;
            if (bitmap != null) {
                paintBackground(bitmap.getDc(), cx, cy, radius);
                _background = reference;
                return bitmap;
            }
        } catch (e) {
        }
        _background = null;
        _backgroundFailed = true;
        return null;
    }

    // Fills the screen with the radial gradient, outermost circle first.
    function paintBackground(dc as Dc, cx as Number, cy as Number, radius as Number) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        // Wider than the spacing so neighboring circles leave no gaps.
        dc.setPenWidth(RING + 1);
        for (var r = radius; r > 0; r -= RING) {
            dc.setColor(glowAt(r, radius, DITHER[(r / RING) % DITHER.size()]), Graphics.COLOR_TRANSPARENT);
            dc.drawCircle(cx, cy, r);
        }
        dc.setPenWidth(1);
    }

    // Background color at a distance from the center, for drawing over it
    // (e.g. the moon icon's crescent).
    function backgroundAt(distance as Number, radius as Number) as Number {
        return glowAt(distance, radius, 50);
    }

    // Gradient color at a distance from the center: glowCenter fading to black
    // at radius, slowly at first so the glow spreads wide (brightness falls
    // with the square of the distance), each channel rounded up or down to a
    // displayable level depending on threshold.
    function glowAt(distance as Number, radius as Number, threshold as Number) as Number {
        if (distance >= radius) {
            return Graphics.COLOR_BLACK;
        }
        var left = radius - distance * distance / radius;
        var r = dither(((glowCenter >> 16) & 0xFF) * left * 100 / radius, 8, threshold);
        var g = dither(((glowCenter >> 8) & 0xFF) * left * 100 / radius, 4, threshold);
        var b = dither((glowCenter & 0xFF) * left * 100 / radius, 8, threshold);
        return (r << 16) | (g << 8) | b;
    }

    // value is a channel in hundredths (0..25500); returns the level just
    // below it, or just above when the remainder passes threshold percent.
    function dither(value as Number, step as Number, threshold as Number) as Number {
        var levelSize = step * 100;
        var level = value / levelSize;
        if ((value % levelSize) * 100 / levelSize > threshold) {
            level += 1;
        }
        var channel = level * step;
        return channel > 0xFF ? 0xFF : channel;
    }

    // Each RGB channel of color multiplied by num/den.
    function scale(color as Number, num as Number, den as Number) as Number {
        var r = ((color >> 16) & 0xFF) * num / den;
        var g = ((color >> 8) & 0xFF) * num / den;
        var b = (color & 0xFF) * num / den;
        return (r << 16) | (g << 8) | b;
    }

    // Hour per the watch's 12/24h setting: 24-hour time is zero-padded
    // ("07"); 12-hour time is not ("7").
    function hourText(hour as Number) as String {
        if (System.getDeviceSettings().is24Hour) {
            return hour.format("%02d");
        }
        hour = hour % 12;
        return (hour == 0 ? 12 : hour).format("%d");
    }

    // Falls back to a fixed system font if the scalable one isn't available.
    function vector(face as String, size as Number, fallback as Graphics.FontDefinition) as Graphics.VectorFont or Graphics.FontDefinition {
        var font = Graphics.getVectorFont({:face => face, :size => size});
        return (font != null) ? font : fallback;
    }
}
