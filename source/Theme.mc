import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Colors, fonts and the background shared by every part of the face. Fonts
// are loaded once; the accent color is re-read whenever settings change.
module Theme {

    const DEFAULT_ACCENT = 0xE10600;
    const LABEL = 0xA0A0A0;
    const DIM = 0x777777;
    const SUN = 0xFFC233;
    const MOON = 0xD8D8E0;
    const BATTERY_LOW = 0xFF3B30;

    // Background: a radial glow from the accent at ACCENT_GLOW percent in the
    // middle to black at the edge. It's a pre-made image per accent
    // (resources/drawables/glow_*.png, from `make glow`), already dithered in
    // x and y to the colors the screen can show (RGB565), so it has no rings
    // and costs one bitmap copy to draw.
    // Brightness of the glow's center, in percent of the accent color. Must
    // match the 24 in the Makefile's glow target.
    const ACCENT_GLOW = 24;

    var accent as Number = DEFAULT_ACCENT;
    var glowCenter as Number = 0;

    // The loaded glow image; null until first drawn and after the accent
    // color changes.
    var _background as WatchUi.BitmapResource? = null;
    // Set when the image couldn't be loaded: draw black instead.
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

    // Draws the glow image for the accent color, loading it on first use.
    function drawBackground(dc as Dc) as Void {
        var image = _background;
        if (image == null && !_backgroundFailed) {
            try {
                image = WatchUi.loadResource(glowResource(accent)) as WatchUi.BitmapResource;
                _background = image;
            } catch (e) {
                _backgroundFailed = true;
            }
        }
        if (image != null) {
            dc.drawBitmap(0, 0, image);
        } else {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
        }
    }

    // The glow image for an accent; red for a color that isn't in the
    // settings list (e.g. from an old settings file).
    function glowResource(color as Number) as ResourceId {
        switch (color) {
            case 0xFF7A00: return Rez.Drawables.GlowOrange;
            case 0xFFB300: return Rez.Drawables.GlowAmber;
            case 0xCCFF00: return Rez.Drawables.GlowVolt;
            case 0x0091FF: return Rez.Drawables.GlowElectricBlue;
            case 0xC8A165: return Rez.Drawables.GlowCoyoteTan;
            case 0x7D8A96: return Rez.Drawables.GlowGunmetal;
            case 0xFFFFFF: return Rez.Drawables.GlowWhite;
            default: return Rez.Drawables.GlowRacingRed;
        }
    }

    // Background color at a distance from the center, for drawing over it
    // (e.g. the moon icon's crescent). Same falloff as the glow images:
    // brightness falls with the square of the distance, reaching black at
    // radius.
    function backgroundAt(distance as Number, radius as Number) as Number {
        if (distance >= radius) {
            return Graphics.COLOR_BLACK;
        }
        return scale(glowCenter, radius * radius - distance * distance, radius * radius);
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
