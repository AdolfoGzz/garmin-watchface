import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// Digital face for round AMOLED screens (built for the Forerunner 965, 454x454).
// Few things, drawn large, over a dark radial gradient:
//
//   - top:     weather icon and temperature
//   - date, between two thin lines
//   - center:  hours (accent) and minutes (white) in Kosugi
//   - below:   AM/PM (12-hour only, accent) and seconds in italic, between lines
//   - bottom:  running VO2 max and battery
//
// There's no always-on view: in low power mode the screen is left black.
class TempoView extends WatchUi.WatchFace {

    // Bottom row: width reserved for the battery icon, space between the VO2
    // label and its value, and space between items (shrunk toward MIN_GAP
    // when the row would reach the round edge).
    const ICON_WIDTH = 36;
    const LABEL_GAP = 8;
    const ITEM_GAP = 40;
    const MIN_GAP = 12;
    // Space kept between any row and the edge of the round screen.
    const EDGE_MARGIN = 10;
    // Battery percent below which the battery turns red.
    const LOW_BATTERY = 20;
    // Vertical position of each row, relative to the center.
    const WEATHER_Y = -160;
    const DATE_Y = -112;
    const TIME_Y = -4;
    const SECONDS_Y = 102;
    const BOTTOM_Y = 154;

    // Lines beside the date and seconds: color, and how far from the round
    // edge they stop.
    const LINE = 0x3A3A3A;
    const LINE_EDGE_GAP = 34;
    // Space between AM/PM and the seconds.
    const SUB_GAP = 12;

    var _lowPower as Boolean = false;
    var _cx as Number = 0;
    var _cy as Number = 0;
    var _radius as Number = 0;

    var _weather as WeatherBadge = new WeatherBadge();
    var _training as Training = new Training();

    function initialize() {
        WatchFace.initialize();
        Theme.loadSettings();
    }

    function onLayout(dc as Dc) as Void {
        _cx = dc.getWidth() / 2;
        _cy = dc.getHeight() / 2;
        _radius = (_cx < _cy ? _cx : _cy);
        Theme.loadFonts();
    }

    function onEnterSleep() as Void {
        _lowPower = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _lowPower = false;
        WatchUi.requestUpdate();
    }

    function onSettingsChanged() as Void {
        Theme.loadSettings();
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        if (_lowPower) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            return;
        }

        var clock = System.getClockTime();
        Theme.drawBackground(dc, _cx, _cy, _radius);
        _weather.draw(dc, _cx, _cy + WEATHER_Y, Theme.largeFont, Theme.backgroundAt(-WEATHER_Y, _radius));
        drawDate(dc, _cx, _cy + DATE_Y);
        drawTime(dc, clock, _cx, _cy + TIME_Y);
        drawSeconds(dc, clock, _cx, _cy + SECONDS_Y);
        drawBottom(dc, _cy + BOTTOM_Y);
    }

    hidden function drawDate(dc as Dc, x as Number, y as Number) as Void {
        var now = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var text = Lang.format("$1$ $2$ $3$", [now.day_of_week, now.day, now.month]).toUpper();
        dc.setColor(Theme.LABEL, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, Theme.labelFont, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        drawSideLines(dc, x, y, dc.getTextWidthInPixels(text, Theme.labelFont));
    }

    // Hours, two-dot colon and minutes, centered on x.
    hidden function drawTime(dc as Dc, clock as System.ClockTime, x as Number, y as Number) as Void {
        var font = Theme.timeFont;
        var hours = Theme.hourText(clock.hour);
        var minutes = clock.min.format("%02d");

        var height = Graphics.getFontHeight(font);
        var gap = height / 10;
        var width = dc.getTextWidthInPixels(hours, font) + 2 * gap + dc.getTextWidthInPixels(minutes, font);
        var colon = x - width / 2 + dc.getTextWidthInPixels(hours, font) + gap;
        var vcenter = Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(Theme.accent, Graphics.COLOR_TRANSPARENT);
        dc.drawText(colon - gap, y, font, hours, Graphics.TEXT_JUSTIFY_RIGHT | vcenter);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(colon + gap, y, font, minutes, Graphics.TEXT_JUSTIFY_LEFT | vcenter);

        dc.setColor(Theme.LABEL, Graphics.COLOR_TRANSPARENT);
        var dot = height / 30 + 1;
        dc.fillCircle(colon, y - height / 8, dot);
        dc.fillCircle(colon, y + height / 8, dot);
    }

    // "PM 45" under the time in italic, centered as one group: small accent
    // AM/PM and white seconds. Just the seconds in 24-hour mode.
    hidden function drawSeconds(dc as Dc, clock as System.ClockTime, x as Number, y as Number) as Void {
        var seconds = clock.sec.format("%02d");
        var meridiem = System.getDeviceSettings().is24Hour ? null : (clock.hour < 12 ? "AM" : "PM");

        var secondsWidth = dc.getTextWidthInPixels(seconds, Theme.italicFont);
        var meridiemWidth = (meridiem == null) ? 0 : dc.getTextWidthInPixels(meridiem, Theme.smallItalicFont) + SUB_GAP;
        var width = meridiemWidth + secondsWidth;
        var left = x - width / 2;
        var vcenter = Graphics.TEXT_JUSTIFY_VCENTER;
        if (meridiem != null) {
            dc.setColor(Theme.accent, Graphics.COLOR_TRANSPARENT);
            dc.drawText(left, y, Theme.smallItalicFont, meridiem, Graphics.TEXT_JUSTIFY_LEFT | vcenter);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + meridiemWidth, y, Theme.italicFont, seconds, Graphics.TEXT_JUSTIFY_LEFT | vcenter);
        drawSideLines(dc, x, y, width);
    }

    // VO2 max and battery, centered as one group. VO2 max has a small gray
    // "VO2" label where the battery has its icon.
    hidden function drawBottom(dc as Dc, y as Number) as Void {
        _training.refresh();

        var vo2 = _training.vo2max;
        var battery = System.getSystemStats().battery;
        var values = [(vo2 == null) ? "--" : vo2.toString(), battery.toNumber() + "%"];
        var prefixes = [dc.getTextWidthInPixels("VO2", Theme.smallFont) + LABEL_GAP, ICON_WIDTH];

        var font = Theme.largeFont;
        var gaps = values.size() - 1;
        var widths = itemWidths(dc, values, prefixes, font);
        var content = widths[values.size()];
        // Long values can't fit in the large font even with tight gaps.
        if (content + MIN_GAP * gaps > rowSpace(y, font)) {
            font = Theme.labelFont;
            widths = itemWidths(dc, values, prefixes, font);
            content = widths[values.size()];
        }
        var gap = (rowSpace(y, font) - content) / gaps;
        gap = gap > ITEM_GAP ? ITEM_GAP : (gap < MIN_GAP ? MIN_GAP : gap);

        var x = _cx - (content + gap * gaps) / 2;
        for (var i = 0; i < values.size(); i++) {
            var color = Graphics.COLOR_WHITE;
            if (i == 0) {
                dc.setColor(Theme.DIM, Graphics.COLOR_TRANSPARENT);
                dc.drawText(x, y, Theme.smallFont, "VO2", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            } else {
                drawBatteryIcon(dc, x + 14, y, battery);
                if (battery < LOW_BATTERY) {
                    color = Theme.BATTERY_LOW;
                }
            }
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + prefixes[i], y, font, values[i], Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            x += widths[i] + gap;
        }
    }

    // Width of each prefix plus value, with their sum as the last element.
    hidden function itemWidths(dc as Dc, values as Array<String>, prefixes as Array<Number>, font as Graphics.VectorFont or Graphics.FontDefinition) as Array<Number> {
        var widths = new Array<Number>[values.size() + 1];
        var total = 0;
        for (var i = 0; i < values.size(); i++) {
            widths[i] = prefixes[i] + dc.getTextWidthInPixels(values[i], font);
            total += widths[i];
        }
        widths[values.size()] = total;
        return widths;
    }

    // Usable width of the round screen across a row of text centered on y,
    // measured at the row's top or bottom (whichever is further from center).
    hidden function rowSpace(y as Number, font as Graphics.VectorFont or Graphics.FontDefinition) as Number {
        var dy = (y - _cy).abs() + Graphics.getFontHeight(font) / 2;
        if (dy >= _radius) {
            return 0;
        }
        return 2 * (Math.sqrt(_radius * _radius - dy * dy).toNumber() - EDGE_MARGIN);
    }

    // Battery outline filled to the charge level; red when low.
    hidden function drawBatteryIcon(dc as Dc, x as Number, y as Number, percent as Float) as Void {
        dc.setColor(Theme.DIM, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawRectangle(x - 13, y - 8, 24, 16);
        dc.setPenWidth(1);
        dc.fillRectangle(x + 11, y - 3, 3, 6);
        var fill = (percent * 18 / 100).toNumber();
        if (fill > 0) {
            dc.setColor(percent < LOW_BATTERY ? Theme.BATTERY_LOW : Theme.DIM, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x - 10, y - 5, fill, 10);
        }
    }

    // Thin lines on both sides of a centered text of the given width,
    // reaching to LINE_EDGE_GAP from the round edge.
    hidden function drawSideLines(dc as Dc, x as Number, y as Number, width as Number) as Void {
        var start = width / 2 + 16;
        var dy = y - _cy;
        var end = Math.sqrt(_radius * _radius - dy * dy).toNumber() - LINE_EDGE_GAP;
        dc.setColor(LINE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(x - end, y, x - start, y);
        dc.drawLine(x + start, y, x + end, y);
        dc.setPenWidth(1);
    }
}
