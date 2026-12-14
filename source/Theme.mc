import Toybox.Graphics;
import Toybox.Math;
import Toybox.WatchUi;

class Theme {
    const BLACK = 0x080808;
    const PANEL = 0x171717;
    const BLUE = 0x193c50;
    const ACCENT = 0x65d4ff;
    const GREEN = 0x59d695;
    const ORANGE = 0xffb74d;
    const RED = 0xef5350;
    const WHITE = 0xffffff;
    const MUTED = 0xaaaaaa;
    const TRACK = 0x242424;
    const VISIBLE_ROWS = 5;

    private var _w = 390;
    private var _h = 390;
    private var _width = 0;
    private var _title;
    private var _body;
    private var _label;
    private var _small;
    private var _large;
    private var _normal;
    private var _icons = [0x65d4ff, 0x59d695, 0xffb74d, 0xae9bfb, 0xef8588];

    function paint(dc, home) {
        _w = dc.getWidth();
        _h = dc.getHeight();
        if (_width != _w) {
            _width = _w;
            _title = sizedFont("RobotoCondensedBold", 34, Graphics.FONT_MEDIUM);
            _body = sizedFont("RobotoCondensedRegular", 29, Graphics.FONT_SMALL);
            _label = sizedFont("RobotoRegular", 20, Graphics.FONT_XTINY);
            _small = sizedFont("RobotoRegular", 18, Graphics.FONT_XTINY);
            _large = sizedFont("RobotoCondensedBold", 72, Graphics.FONT_NUMBER_HOT);
            _normal = sizedFont("RobotoCondensedBold", 56, Graphics.FONT_NUMBER_HOT);
        }
        dc.setColor(WHITE, BLACK);
        dc.clear();
        if (home.screen == :otp) { code(dc, home.otp); return; }
        if (home.screen == :accounts || home.screen == :settings || home.screen == :groups) {
            list(dc, home);
        } else {
            state(dc, home);
        }
    }

    function scale(value) { return (_w * value / 390.0).toNumber(); }

    private function sizedFont(face, size, fallback) {
        var found = Graphics.getVectorFont({:face => face, :size => scale(size)});
        return found == null ? fallback : found;
    }

    private function drawLabel(dc, x, y, type, label, color, justify) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, type, label, justify | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function center(dc, y, type, label, color) {
        drawLabel(dc, _w / 2, _h * y, type, label, color, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function fit(dc, label, fontType, maxWidth) {
        if (dc.getTextWidthInPixels(label, fontType) <= maxWidth) { return label; }
        var length = label.length();
        while (length > 0 && dc.getTextWidthInPixels(label.substring(0, length) + "…", fontType) > maxWidth) {
            length -= 1;
        }
        return label.substring(0, length) + "…";
    }

    private function wrapped(dc, label, y, color) {
        var lines = label;
        // Native TextArea handles wrapping at word boundaries and preserves line breaks.
        var area = new WatchUi.TextArea({
            :text => lines, :color => color, :font => _label,
            :locX => scale(56), :locY => (_h * y).toNumber(),
            :width => _w - scale(112), :height => scale(82),
            :justification => Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        });
        area.draw(dc);
    }

    private function state(dc, home) {
        iconMark(dc, _w / 2, _h * 0.195);
        center(dc, 0.345, _title, fit(dc, home.title, _title, scale(282)), ACCENT);
        wrapped(dc, home.message, 0.425, WHITE);
        center(dc, 0.76, _small, fit(dc, home.status, _small, scale(260)), MUTED);
    }

    private function iconMark(dc, x, y) {
        var radius = scale(22);
        dc.setColor(PANEL, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, radius);
        dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(scale(2));
        dc.drawArc(x, y, radius, Graphics.ARC_CLOCKWISE, 90, 207);
        dc.setPenWidth(scale(3));
        dc.drawLine(x - scale(8), y, x - scale(2), y + scale(6));
        dc.drawLine(x - scale(2), y + scale(6), x + scale(10), y - scale(7));
    }

    private function windowStart(home) {
        var highest = home.rows.size() - VISIBLE_ROWS;
        if (highest < 0) { highest = 0; }
        var start = home.cursor - 2;
        if (start < 0) { return 0; }
        return start > highest ? highest : start;
    }

    private function list(dc, home) {
        center(dc, 0.155, _title, fit(dc, home.title, _title, scale(248)), ACCENT);
        if (home.rows.size() == 0) { wrapped(dc, home.message, 0.396, MUTED); }
        var start = windowStart(home);
        for (var line = 0; line < VISIBLE_ROWS && start + line < home.rows.size(); line += 1) {
            var index = start + line;
            var y = _h * (0.283 + line * 0.113);
            var x = scale(line == 0 || line == 4 ? 48 : 35);
            var right = _w - x;
            var rowHeight = scale(41);
            var chosen = index == home.cursor;
            if (chosen) {
                dc.setColor(BLUE, Graphics.COLOR_TRANSPARENT);
                dc.fillRoundedRectangle(x, y - rowHeight / 2, right - x, rowHeight, scale(16));
            }
            var record = home.rows[index];
            if (home.screen == :accounts) {
                var dot = home.prefs.fav(record.id) ? ORANGE : _icons[record.id % _icons.size()];
                dc.setColor(dot, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x + scale(18), y, scale(4));
                var username = Config.flag("usernames") && record.username.length() > 0 && !record.service.equals(record.username);
                var labelX = x + scale(33);
                var labelWidth = right - labelX - scale(30);
                drawLabel(dc, labelX, y - (username ? scale(8) : 0), _body, fit(dc, record.service, _body, labelWidth),
                    WHITE, Graphics.TEXT_JUSTIFY_LEFT);
                if (username) {
                    drawLabel(dc, labelX, y + scale(11), _small, fit(dc, record.username, _small, labelWidth),
                        MUTED, Graphics.TEXT_JUSTIFY_LEFT);
                }
            } else {
                var itemX = x + scale(18);
                drawLabel(dc, itemX, y, _body, fit(dc, record[1], _body, right - itemX - scale(29)),
                    WHITE, Graphics.TEXT_JUSTIFY_LEFT);
            }
            dc.setColor(chosen ? ACCENT : MUTED, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(scale(2));
            var chevron = right - scale(17);
            dc.drawLine(chevron - scale(3), y - scale(4), chevron + scale(1), y);
            dc.drawLine(chevron + scale(1), y, chevron - scale(3), y + scale(4));
        }
        if (home.rows.size() > VISIBLE_ROWS) {
            var railH = _h * 0.30;
            var top = _h * 0.35;
            var thumb = railH * VISIBLE_ROWS / home.rows.size();
            var edge = _w - scale(22);
            dc.setPenWidth(scale(3));
            dc.setColor(TRACK, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(edge, top, edge, top + railH);
            dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
            var offset = railH * start / home.rows.size();
            dc.drawLine(edge, top + offset, edge, top + offset + thumb);
        }
        center(dc, 0.845, _label, fit(dc, home.status, _label, scale(230)), MUTED);
    }

    private function code(dc, session) {
        var radius = (_w < _h ? _w : _h) * 0.468;
        var remaining = session.remaining();
        var account = session.account;
        if (account == null) { return; }
        var seconds = (remaining + 999) / 1000;
        var warning = Config.numberSetting("warning", 5, 1, 30);
        var color = remaining == 0 ? RED : seconds <= warning ? ORANGE : GREEN;
        dc.setColor(TRACK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(scale(4));
        dc.drawCircle(_w / 2, _h / 2, radius);
        if (remaining > 0) {
            var angle = 360.0 * remaining / (session.code.period * 1000);
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(_w / 2, _h / 2, radius, Graphics.ARC_COUNTER_CLOCKWISE, 90, (90 + angle.toNumber()) % 360);
        }
        center(dc, 0.282, _title, fit(dc, account.service, _title, scale(270)), WHITE);
        if (Config.flag("usernames") && !account.service.equals(account.username)) {
            center(dc, 0.366, _label, fit(dc, account.username, _label, scale(270)), MUTED);
        }
        if (remaining > 0) {
            var type = session.code.text.length() > 7 ? _normal : _large;
            center(dc, 0.515, type, session.code.text, WHITE);
            center(dc, 0.653, _label, seconds + (seconds == 1 ? " second left" : " seconds left"), color);
        } else {
            center(dc, 0.505, _normal, account.digits == 8 ? "–––– ––––" : "––– –––", MUTED);
            wrapped(dc, session.status, 0.56, session.busy ? ACCENT : color);
        }
        center(dc, 0.783, _small, Config.flag("autoRefresh") ? "Auto refresh" : "Manual refresh", MUTED);
    }

    function tap(home, point) {
        if (home.screen == :otp || home.screen == :message || home.screen == :token || home.screen == :confirm) {
            home.selectOrToken();
            return true;
        }
        if (home.rows.size() == 0 || point[0] < scale(36) || point[0] > _w - scale(36)) { return false; }
        var localRow = Math.floor((point[1] / (_h * 1.0) - 0.2265) / 0.113).toNumber();
        var index = windowStart(home) + localRow;
        if (localRow < 0 || localRow >= VISIBLE_ROWS || index >= home.rows.size()) { return false; }
        home.cursor = index;
        home.selectOrToken();
        return true;
    }
}
