import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Weather;

// Current temperature with a small drawn weather icon, for the top of the
// face. Conditions are re-read at most once a minute.
class WeatherBadge {

    const REFRESH = 60;
    // Icons are drawn at SCALE/3 of their 32px design size.
    const SCALE = 4;
    const ICON_WIDTH = 54;

    const CLOUD = 0xC8C8C8;
    const RAIN = 0x4DA6FF;

    var _temperature as Number? = null;
    var _icon as Symbol = :none;
    var _readAt as Number = 0;

    // Icon and temperature centered as one group on (cx, y); nothing when
    // there's no weather data. background is the color behind the icon, used
    // to cut the moon's crescent.
    function draw(dc as Dc, cx as Number, y as Number, font as Graphics.VectorFont or Graphics.FontDefinition, background as Number) as Void {
        refresh();
        if (_temperature == null) {
            return;
        }
        var text = _temperature + "°";
        var textWidth = dc.getTextWidthInPixels(text, font);
        var iconWidth = (_icon == :none) ? 0 : ICON_WIDTH;
        var left = cx - (iconWidth + textWidth) / 2;

        if (iconWidth > 0) {
            drawIcon(dc, left + iconWidth / 2 - 4, y, _icon, isNight(), background);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + iconWidth, y, font, text, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    hidden function refresh() as Void {
        var now = Time.now().value();
        // abs() so a clock that jumps backwards (time zone change) still refreshes.
        if (_readAt != 0 && (now - _readAt).abs() < REFRESH) {
            return;
        }
        _readAt = now;

        var conditions = Weather.getCurrentConditions();
        _temperature = null;
        _icon = :none;
        if (conditions == null) {
            return;
        }
        var celsius = conditions.temperature;
        if (celsius != null) {
            var degrees = celsius.toFloat();
            if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
                degrees = degrees * 9.0 / 5.0 + 32.0;
            }
            _temperature = Math.round(degrees).toNumber();
        }
        var condition = conditions.condition;
        if (condition != null) {
            _icon = iconFor(condition);
        }
    }

    // 6 PM to 6 AM shows the night version of the clear and partly cloudy icons.
    hidden function isNight() as Boolean {
        var hour = System.getClockTime().hour;
        return hour < 6 || hour >= 18;
    }

    hidden function iconFor(condition as Number) as Symbol {
        if ([Weather.CONDITION_CLEAR, Weather.CONDITION_MOSTLY_CLEAR, Weather.CONDITION_FAIR,
             Weather.CONDITION_PARTLY_CLEAR].indexOf(condition) >= 0) {
            return :clear;
        }
        if ([Weather.CONDITION_PARTLY_CLOUDY, Weather.CONDITION_THIN_CLOUDS].indexOf(condition) >= 0) {
            return :partly;
        }
        if ([Weather.CONDITION_THUNDERSTORMS, Weather.CONDITION_SCATTERED_THUNDERSTORMS,
             Weather.CONDITION_CHANCE_OF_THUNDERSTORMS, Weather.CONDITION_TROPICAL_STORM,
             Weather.CONDITION_HURRICANE, Weather.CONDITION_TORNADO, Weather.CONDITION_SQUALL].indexOf(condition) >= 0) {
            return :storm;
        }
        if ([Weather.CONDITION_SNOW, Weather.CONDITION_LIGHT_SNOW, Weather.CONDITION_HEAVY_SNOW,
             Weather.CONDITION_CHANCE_OF_SNOW, Weather.CONDITION_CLOUDY_CHANCE_OF_SNOW, Weather.CONDITION_FLURRIES,
             Weather.CONDITION_RAIN_SNOW, Weather.CONDITION_LIGHT_RAIN_SNOW, Weather.CONDITION_HEAVY_RAIN_SNOW,
             Weather.CONDITION_CHANCE_OF_RAIN_SNOW, Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN_SNOW,
             Weather.CONDITION_WINTRY_MIX, Weather.CONDITION_SLEET, Weather.CONDITION_ICE_SNOW,
             Weather.CONDITION_ICE, Weather.CONDITION_HAIL].indexOf(condition) >= 0) {
            return :snow;
        }
        if ([Weather.CONDITION_RAIN, Weather.CONDITION_LIGHT_RAIN, Weather.CONDITION_HEAVY_RAIN,
             Weather.CONDITION_SHOWERS, Weather.CONDITION_LIGHT_SHOWERS, Weather.CONDITION_HEAVY_SHOWERS,
             Weather.CONDITION_SCATTERED_SHOWERS, Weather.CONDITION_CHANCE_OF_SHOWERS,
             Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN, Weather.CONDITION_DRIZZLE,
             Weather.CONDITION_FREEZING_RAIN, Weather.CONDITION_UNKNOWN_PRECIPITATION].indexOf(condition) >= 0) {
            return :rain;
        }
        if ([Weather.CONDITION_FOG, Weather.CONDITION_MIST, Weather.CONDITION_HAZE, Weather.CONDITION_HAZY,
             Weather.CONDITION_SMOKE, Weather.CONDITION_DUST, Weather.CONDITION_SAND,
             Weather.CONDITION_SANDSTORM, Weather.CONDITION_VOLCANIC_ASH, Weather.CONDITION_WINDY].indexOf(condition) >= 0) {
            return :fog;
        }
        return :cloud;
    }

    // Design size to drawn size.
    hidden function s(value as Number) as Number {
        return value * SCALE / 3;
    }

    // Centered on (x, y); offsets below are in the 32px design size.
    hidden function drawIcon(dc as Dc, x as Number, y as Number, icon as Symbol, night as Boolean, background as Number) as Void {
        if (icon == :clear) {
            if (night) {
                drawMoon(dc, x, y, s(10), background);
            } else {
                drawSun(dc, x, y, s(7));
            }
            return;
        }
        if (icon == :fog) {
            dc.setColor(CLOUD, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(s(3));
            dc.drawLine(x - s(13), y - s(8), x + s(13), y - s(8));
            dc.drawLine(x - s(9), y, x + s(15), y);
            dc.drawLine(x - s(13), y + s(8), x + s(11), y + s(8));
            dc.setPenWidth(1);
            return;
        }
        if (icon == :partly) {
            if (night) {
                drawMoon(dc, x + s(5), y - s(7), s(8), background);
            } else {
                drawSun(dc, x + s(6), y - s(7), s(5));
            }
            drawCloud(dc, x - s(2), y + s(3));
            return;
        }

        var precip = (icon == :rain || icon == :snow || icon == :storm);
        drawCloud(dc, x, precip ? y - s(5) : y);
        if (icon == :rain) {
            dc.setColor(RAIN, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(s(2));
            for (var i = -1; i <= 1; i++) {
                dc.drawLine(x + s(i * 8 + 2), y + s(8), x + s(i * 8 - 1), y + s(15));
            }
            dc.setPenWidth(1);
        } else if (icon == :snow) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            for (var i = -1; i <= 1; i++) {
                dc.fillCircle(x + s(i * 8), y + s(11 + (i == 0 ? 3 : 0)), s(2));
            }
        } else if (icon == :storm) {
            dc.setColor(Theme.SUN, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[x + s(2), y + s(4)], [x - s(4), y + s(12)], [x, y + s(12)],
                            [x - s(3), y + s(19)], [x + s(5), y + s(9)], [x + s(1), y + s(9)]]);
        }
    }

    hidden function drawCloud(dc as Dc, x as Number, y as Number) as Void {
        dc.setColor(CLOUD, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - s(7), y + s(2), s(6));
        dc.fillCircle(x + s(1), y - s(3), s(8));
        dc.fillCircle(x + s(9), y + s(2), s(6));
        dc.fillRectangle(x - s(7), y + s(2), s(16), s(7));
    }

    hidden function drawSun(dc as Dc, x as Number, y as Number, r as Number) as Void {
        dc.setColor(Theme.SUN, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, r);
        dc.setPenWidth(s(2));
        var inner = r + s(3);
        var outer = r + s(7);
        for (var i = 0; i < 8; i++) {
            var a = Math.PI * i / 4;
            var c = Math.cos(a);
            var n = Math.sin(a);
            dc.drawLine(x + inner * c, y + inner * n, x + outer * c, y + outer * n);
        }
        dc.setPenWidth(1);
    }

    // A crescent: a full disc with a bite drawn in the background color.
    hidden function drawMoon(dc as Dc, x as Number, y as Number, r as Number, background as Number) as Void {
        dc.setColor(Theme.MOON, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, r);
        dc.setColor(background, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x + r / 2 + 1, y - r / 3, r - 1);
    }
}
