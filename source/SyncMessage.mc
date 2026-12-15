import Toybox.Communications;

module SyncMessage {
    function describe(status) {
        if (status == 401 || status == 403) { return "Check or replace your access token."; }
        if (status == 404) { return "Check the HTTPS installation URL."; }
        if (status == 429) { return "Server rate limit. Try again later."; }
        if (status >= 500) { return "2FAuth is unavailable. Try again later."; }
        if (status >= 300 && status < 400) { return "Use the final HTTPS server URL."; }
        if (status == Communications.SECURE_CONNECTION_REQUIRED) { return "Check HTTPS and the server certificate."; }
        if (status == Communications.NETWORK_RESPONSE_TOO_LARGE ||
            status == Communications.NETWORK_RESPONSE_OUT_OF_MEMORY ||
            status == Communications.STORAGE_FULL) { return "The account list exceeds watch limits."; }
        if (status == Communications.INVALID_HTTP_BODY_IN_NETWORK_RESPONSE ||
            status == Communications.UNSUPPORTED_CONTENT_TYPE_IN_RESPONSE) { return "2FAuth sent an unsupported response."; }
        return "Check Garmin Connect and your server.";
    }
}
