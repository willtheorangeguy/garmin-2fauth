import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

class TwoFAuthApp extends Application.AppBase {
    private var _home;
    function initialize() { AppBase.initialize(); }

    function getInitialView() {
        _home = new HomeView();
        return [_home, new HomeInput(_home)];
    }

    function onSettingsChanged() as Void {
        if (_home != null) { _home.reloadConfig(); }
    }

    function onStop(state) as Void {
        if (_home != null) { _home.shutdown(); }
        _home = null;
    }

    function getGlanceView() {
        return [new AuthGlance()];
    }
}

(:glance)
class AuthGlance extends WatchUi.GlanceView {
    function initialize() { GlanceView.initialize(); }

    function onUpdate(dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var height = dc.getHeight();
        var x = dc.getWidth() * 0.06;
        var align = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(0x65d4ff, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, height * 0.32, Graphics.FONT_SMALL, "2FAuth", align);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var paired = System.getDeviceSettings().phoneConnected;
        dc.drawText(x, height * 0.65, Graphics.FONT_XTINY,
            paired ? "Linked • Open" : "Offline • Open", align);
    }
}

class HomeView extends WatchUi.View {
    const ALL = -2;
    const FAVOURITES = -1;

    var screen = :message;
    var title = "2FAuth";
    var message = "";
    var status = "";
    var rows = [];
    var cursor = 0;
    var group = ALL;
    var clipped = false;
    var otp;
    var prefs;
    var theme;

    private var _api;
    private var _timer;
    private var _visible = false;
    private var _activity = 0;
    private var _request = null;
    private var _accounts = [];
    private var _groups = [];
    private var _instance = "";
    private var _draftUrl = null;
    private var _sessionUrl = null;
    private var _enrolled = false;
    private var _unlocked = false;
    private var _groupPending = false;
    private var _defaultGroupPending = false;
    private var _returnFocus = 0;
    private var _first = true;

    function initialize() {
        View.initialize();
        _timer = new Timer.Timer();
        _api = new TwoFAuthClient(method(:receive));
        otp = new OtpSession(_api);
        prefs = new Preferences();
        theme = new Theme();
    }

    function onShow() as Void {
        _visible = true;
        interact();
        _timer.start(method(:tick), 250, true);
        if (_first) {
            _first = false;
            reloadConfig();
        }
    }

    function onHide() as Void {
        _visible = false;
        _timer.stop();
        if (screen == :otp) {
            cancel();
            accountList(_returnFocus);
        }
    }

    function shutdown() {
        _timer.stop();
        _api.clear();
        otp.clear();
        _draftUrl = null;
        _sessionUrl = null;
        _accounts = [];
        _groups = [];
        rows = [];
        prefs.detach();
    }

    function onUpdate(dc) as Void { theme.paint(dc, self); }

    function interact() { _activity = System.getTimer(); }

    function tick() {
        if (!_visible) { return; }
        var limit = Config.numberSetting("lockSeconds", 60, 0, 600);
        var elapsed = System.getTimer() - _activity;
        if (_unlocked && limit > 0 && (elapsed < 0 || elapsed >= limit * 1000)) {
            lock();
            return;
        }
        if (screen == :otp) {
            var before = _lastSecond;
            var previousStatus = otp.status;
            otp.tick();
            var current = (otp.remaining() + 999) / 1000;
            _lastSecond = current;
            if (before != current || !previousStatus.equals(otp.status)) { WatchUi.requestUpdate(); }
        }
    }

    private var _lastSecond = -1;

    function cancel() {
        _request = null;
        _api.cancel();
        otp.clear();
    }

    function reloadConfig() {
        _sessionUrl = null;
        _draftUrl = null;
        load(Config.stringSetting("baseUrl"), Config.trim(Config.stringSetting("token")), false);
    }

    function load(rawBase, token, temporary) {
        shutdownSession();
        _instance = temporary ? "Session" : ResponseParser.label(Config.stringSetting("instanceName"));
        _enrolled = Config.trim(rawBase).length() > 0 && token.length() > 0;
        if (!_enrolled) {
            showMessage("Set up 2FAuth", "Enter your server in Garmin Connect IQ settings.", "Hold UP for settings");
            return;
        }
        var base = Config.normalize(rawBase);
        if (base == null) {
            showMessage("Invalid server URL", "Enter the full HTTPS installation URL.", "");
            return;
        }
        if (!Config.validToken(token)) {
            showMessage("Invalid access token", "Check the token in settings.", "");
            return;
        }
        if (!Config.transportPermits(token)) {
            showMessage("Preview build", "Use a synthetic fixture token. Real tokens are disabled.", "");
            return;
        }
        if (temporary) { _sessionUrl = base; }
        _api.configure(base, temporary ? token : null);
        if (!temporary) { prefs.select(base); }
        _unlocked = true;
        var initial = Config.numberSetting("defaultGroup", ALL, ALL, 2147483647);
        group = initial;
        _defaultGroupPending = initial > 0;
        refresh();
    }

    function shutdownSession() {
        _request = null;
        _api.clear();
        otp.clear();
        _accounts = [];
        _groups = [];
        rows = [];
        _unlocked = false;
        _returnFocus = 0;
        _groupPending = false;
        _defaultGroupPending = false;
        clipped = false;
        group = ALL;
        status = "";
        prefs.detach();
    }

    function lock() {
        _sessionUrl = null;
        _draftUrl = null;
        shutdownSession();
        showMessage("2FAuth locked", "Press START to reopen", "");
    }

    function showMessage(heading, detail, footer) {
        title = heading;
        message = detail;
        status = footer;
        screen = :message;
        rows = [];
        cursor = 0;
        WatchUi.requestUpdate();
    }

    function refresh() {
        if (!_unlocked) { reloadConfig(); return; }
        cancel();
        showMessage("2FAuth", "Loading accounts", "");
        _request = :accounts;
        if (!_api.accounts()) {
            _request = null;
            showMessage("Connection unavailable", _api.retrySeconds() > 0 ?
                "Too many requests. Wait one minute." : "Check Garmin Connect and your server.", "START to retry");
        }
    }

    function receive(response, data, started) {
        var kind = _request;
        if (kind == null || !_unlocked) { return; }
        if (kind == :otp) {
            otp.receive(response, data, started);
            WatchUi.requestUpdate();
            return;
        }
        _request = null;
        if (kind == :groups) {
            var parsed = response == 200 ? ResponseParser.groups(data) : null;
            _groups = parsed == null ? [] : parsed;
            _groupPending = false;
            if (screen == :groups) { groupList(parsed == null ? "Groups unavailable" : ""); }
            return;
        }
        if (response != 200) {
            showMessage("Connection unavailable", _api.describe(response), "START to retry");
            return;
        }
        var parsed = ResponseParser.accounts(data);
        if (parsed == null) {
            showMessage("Unsupported response", "The server sent an unreadable account list.", "START to retry");
            return;
        }
        clipped = data.size() > ResponseParser.LIMIT;
        _accounts = parsed;
        var keep = Config.flag("remember") ? prefs.last : 0;
        if (_defaultGroupPending) {
            var found = false;
            for (var i = 0; i < _accounts.size(); i += 1) {
                if (_accounts[i].group == group) { found = true; break; }
            }
            if (!found) { group = ALL; }
            _defaultGroupPending = false;
        }
        accountList(keep);
    }

    function sortKey(item, mode) {
        if (mode == 0 && prefs.fav(item.id)) { return "0" + item.service.toLower(); }
        return "1" + item.service.toLower();
    }

    function accountList(focus) {
        rows = [];
        var mode = Config.numberSetting("sorting", 0, 0, 2);
        var keys = [];
        for (var i = 0; i < _accounts.size(); i += 1) {
            var item = _accounts[i];
            if (group == FAVOURITES && !prefs.fav(item.id) || group >= 0 && item.group != group) { continue; }
            if (mode == 2) { rows.add(item); continue; }
            var key = sortKey(item, mode);
            var index = keys.size();
            keys.add(key);
            rows.add(item);
            while (index > 0 && key.compareTo(keys[index - 1]) < 0) {
                keys[index] = keys[index - 1];
                rows[index] = rows[index - 1];
                index -= 1;
            }
            keys[index] = key;
            rows[index] = item;
        }
        cursor = 0;
        for (var j = 0; j < rows.size(); j += 1) {
            if (rows[j].id == focus) { cursor = j; break; }
        }
        screen = :accounts;
        title = group == FAVOURITES ? "Favourites" : "2FAuth";
        if (group == 0) { title = "Ungrouped"; }
        for (var k = 0; k < _groups.size(); k += 1) {
            if (_groups[k][0] == group) { title = _groups[k][1]; break; }
        }
        message = group == FAVOURITES ? "No favourites yet" : "No accounts available";
        status = rows.size() + (rows.size() == 1 ? " account" : " accounts");
        if (clipped) { status = status + " • limited list"; }
        WatchUi.requestUpdate();
    }

    function groupList(footer) {
        screen = :groups;
        title = "Groups";
        rows = [[ALL, "All accounts"], [FAVOURITES, "Favourites"]];
        for (var i = 0; i < _groups.size(); i += 1) { rows.add(_groups[i]); }
        rows.add([0, "Ungrouped"]);
        if (cursor >= rows.size()) { cursor = 0; }
        status = footer;
        WatchUi.requestUpdate();
    }

    function openGroups() {
        cancel();
        cursor = 0;
        if (!_groupPending) {
            _request = :groups;
            _groupPending = _api.groups();
            if (!_groupPending) { _request = null; }
        }
        groupList(_groupPending ? "Loading groups" : "");
    }

    function settings() {
        cancel();
        _groupPending = false;
        screen = :settings;
        title = "Settings";
        var refreshLabel = Config.flag("autoRefresh") ? "Auto refresh: on" : "Auto refresh: off";
        var userLabel = Config.flag("usernames") ? "Usernames: shown" : "Usernames: hidden";
        rows = [[:refresh, "Refresh accounts"], [:groups, "Browse groups"], [:favorite, "Toggle favourite"],
                [:auto, refreshLabel], [:users, userLabel], [:sort, sortLabel()], [:lock, "Lock app"],
                [:session, "Session setup"], [:clear, "Clear local metadata"], [:forget, "Remove access token"],
                [:status, "Connection status"], [:about, "About"]];
        cursor = 0;
        status = _instance.length() == 0 ? "2FAuth" : _instance;
        WatchUi.requestUpdate();
    }

    function sortLabel() {
        return ["Sort: favourites first", "Sort: alphabetical", "Sort: server order"][Config.numberSetting("sorting", 0, 0, 2)];
    }

    function move(delta) {
        if (rows.size() == 0) { return; }
        var next = cursor + delta;
        if (next >= 0 && next < rows.size()) {
            cursor = next;
            if (screen == :accounts) { _returnFocus = rows[cursor].id; }
            WatchUi.requestUpdate();
        }
    }

    function select() {
        if (screen == :accounts && rows.size() > 0) { openOtp(rows[cursor]); }
        else if (screen == :otp) { otp.manual(); WatchUi.requestUpdate(); }
        else if (screen == :groups && rows.size() > 0) {
            group = rows[cursor][0];
            cancel();
            _groupPending = false;
            accountList(0);
        } else if (screen == :settings) { option(rows[cursor][0]); }
        else if (screen == :confirm) {
            Config.clearCredentials();
            prefs.clear();
            reloadConfig();
        } else if (screen == :info) { settings(); }
        else if (screen == :message) {
            if (_unlocked) { refresh(); }
            else { reloadConfig(); }
        }
    }

    function openOtp(account) {
        cancel();
        _request = :otp;
        _returnFocus = account.id;
        if (_sessionUrl == null) { prefs.remember(account.id); }
        screen = :otp;
        rows = [];
        _lastSecond = -1;
        otp.start(account);
        WatchUi.requestUpdate();
    }

    function option(choice) {
        if (choice == :refresh) { refresh(); }
        else if (choice == :groups && _unlocked) { openGroups(); }
        else if (choice == :lock) { lock(); }
        else if (choice == :session) { openText(false); }
        else if (choice == :forget) {
            showMessage("Remove access token?", "Also clear the URL and local favourites.", "START to confirm");
            screen = :confirm;
        } else if (choice == :clear) {
            prefs.clear();
            info("Local data cleared", "Favourites and the last selection were removed.");
        } else if (choice == :about) {
            info("2FAuth for Garmin", "Version 0.1.0\nUnofficial community client");
        } else if (choice == :status) {
            info("Connection", _accounts.size() > 0 ? "Account list loaded." : "Open Garmin Connect and refresh accounts.");
        } else if (choice == :favorite && _unlocked && _returnFocus > 0) {
            prefs.toggle(_returnFocus);
            info(prefs.fav(_returnFocus) ? "Favourite saved" : "Favourite removed", "Find favourites in Groups.");
        } else if (choice == :favorite || choice == :groups) {
            info("Accounts unavailable", "Load accounts or select an account first.");
        } else {
            var current = cursor;
            if (choice == :auto) { Properties.setValue("autoRefresh", !Config.flag("autoRefresh")); }
            if (choice == :users) { Properties.setValue("usernames", !Config.flag("usernames")); }
            if (choice == :sort) { Properties.setValue("sorting", (Config.numberSetting("sorting", 0, 0, 2) + 1) % 3); }
            settings();
            cursor = current;
        }
    }

    function info(heading, detail) {
        showMessage(heading, detail, "BACK to settings");
        screen = :info;
    }

    function back() {
        if (screen == :otp || screen == :groups || screen == :settings) {
            cancel();
            _groupPending = false;
            if (_unlocked) { accountList(_returnFocus); }
            else { reloadConfig(); }
            return true;
        }
        if (screen == :confirm || screen == :info || screen == :token) { settings(); return true; }
        return false;
    }

    function openText(tokenStage) {
        if (!(WatchUi has :TextPicker)) {
            info("Session setup unavailable", "Use Connect IQ settings or a sideload SET file.");
            return;
        }
        WatchUi.pushView(new WatchUi.TextPicker(""), new SetupInput(self, tokenStage), WatchUi.SLIDE_IMMEDIATE);
    }

    function input(value, tokenStage) {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        if (tokenStage) {
            var url = _draftUrl;
            _draftUrl = null;
            if (url != null) { load(url, Config.trim(value), true); }
        } else {
            _draftUrl = Config.normalize(value);
            if (_draftUrl == null) { info("Invalid server URL", "Enter the full HTTPS installation URL."); }
            else { info("URL accepted", "Press START to enter the session token."); screen = :token; }
        }
    }

    function selectOrToken() {
        if (screen == :token) { openText(true); }
        else { select(); }
    }

    function cancelInput() {
        _draftUrl = null;
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        settings();
    }
}

class HomeInput extends WatchUi.BehaviorDelegate {
    private var _home;
    function initialize(home) { BehaviorDelegate.initialize(); _home = home; }
    function onPreviousPage() as Boolean { _home.interact(); _home.move(-1); return true; }
    function onNextPage() as Boolean { _home.interact(); _home.move(1); return true; }
    function onSelect() as Boolean { _home.interact(); _home.selectOrToken(); return true; }
    function onBack() as Boolean { _home.interact(); return _home.back(); }
    function onMenu() as Boolean { _home.interact(); _home.settings(); return true; }
    function onKey(event) as Boolean {
        var key = event.getKey();
        if (key == WatchUi.KEY_UP) { return onPreviousPage(); }
        if (key == WatchUi.KEY_DOWN) { return onNextPage(); }
        return false;
    }
    function onSwipe(event) as Boolean {
        var direction = event.getDirection();
        if (direction == WatchUi.SWIPE_UP) { return onNextPage(); }
        if (direction == WatchUi.SWIPE_DOWN) { return onPreviousPage(); }
        if (direction == WatchUi.SWIPE_RIGHT) { return onBack(); }
        return false;
    }
    function onTap(event) as Boolean {
        _home.interact();
        return _home.theme.tap(_home, event.getCoordinates());
    }
}

class SetupInput extends WatchUi.TextPickerDelegate {
    private var _home;
    private var _tokenStage;
    function initialize(home, tokenStage) {
        TextPickerDelegate.initialize();
        _home = home;
        _tokenStage = tokenStage;
    }
    function onTextEntered(text) as Boolean { _home.input(text, _tokenStage); return true; }
    function onCancel() as Boolean { _home.cancelInput(); return true; }
}
