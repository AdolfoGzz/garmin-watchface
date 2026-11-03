import Toybox.Lang;
import Toybox.Time;
import Toybox.UserProfile;

// Running VO2 max for the bottom row. It changes at most once a day, so it's
// re-read at most every five minutes.
class Training {

    const REFRESH = 5 * 60;

    // Running VO2 max from the user profile; null when the watch has none yet.
    var vo2max as Number? = null;
    var _readAt as Number = 0;

    function refresh() as Void {
        var now = Time.now().value();
        if (_readAt != 0 && (now - _readAt).abs() < REFRESH) {
            return;
        }
        _readAt = now;

        var profile = UserProfile.getProfile();
        vo2max = (profile has :vo2maxRunning) ? profile.vo2maxRunning : null;
    }
}
