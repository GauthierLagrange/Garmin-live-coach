import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Sensor;
import Toybox.Timer;
import Toybox.Communications;
import Toybox.Time;
import Toybox.Lang;
import Toybox.System;

class GarminLiveTelemetryView extends WatchUi.View {

    private var _timer as Timer.Timer?;
    private var _heartRate as Number = 0;
    private var _statusText as String = "Init...";
    private var _packetCount as Number = 0;

    // URL cible locale pour le test simulateur (à remplacer par l'URL HTTPS du homelab ensuite)
    private const TARGET_URL = "http://127.0.0.1:8000/telemetry";

    function initialize() {
        View.initialize();
    }

    function onShow() as Void {
        // Active le capteur cardiaque
        Sensor.setEnabledSensors([Sensor.SENSOR_HEARTRATE]);
        Sensor.enableSensorEvents(method(:onSensorEvent));

        // Démarre une boucle stricte à 1 Hz (1000 ms)
        _timer = new Timer.Timer();
        _timer.start(method(:onTimerTick), 1000, true);
    }

    function onHide() as Void {
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
        Sensor.enableSensorEvents(null);
    }

    function onSensorEvent(sensorInfo as Sensor.Info) as Void {
        if (sensorInfo.heartRate != null) {
            _heartRate = sensorInfo.heartRate;
            WatchUi.requestUpdate();
        }
    }

    function onTimerTick() as Void {
        sendTelemetry();
    }

    private function sendTelemetry() as Void {
        var payload = {
            "device_id" => "epix-pro-47mm",
            "timestamp" => Time.now().value(),
            "heart_rate" => _heartRate
        };

        var options = {
            :method => Communications.HTTP_REQUEST_METHOD_POST,
            :headers => {
                "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON
            },
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        };

        Communications.makeWebRequest(
            TARGET_URL,
            payload,
            options,
            method(:onReceiveResponse)
        );
    }

    function onReceiveResponse(responseCode as Number, data as Dictionary or String or Null) as Void {
        if (responseCode == 200) {
            _packetCount++;
            _statusText = "OK (#" + _packetCount + ")";
        } else {
            _statusText = "Err HTTP: " + responseCode;
        }
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        var centerX = dc.getWidth() / 2;
        var height = dc.getHeight();

        // Titre bien haut (18% de l'écran)
        dc.drawText(centerX, height * 0.18, Graphics.FONT_XTINY, "LIVE TELEMETRY", Graphics.TEXT_JUSTIFY_CENTER);

        // Chiffre cardio au centre (sans lettres pour éviter les rectangles vides)
        dc.drawText(centerX, height * 0.45, Graphics.FONT_NUMBER_MEDIUM, _heartRate.toString(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Unité BPM sous le chiffre (65% de l'écran)
        dc.drawText(centerX, height * 0.65, Graphics.FONT_TINY, "BPM", Graphics.TEXT_JUSTIFY_CENTER);

        // Statut HTTP en bas (78% de l'écran)
        dc.drawText(centerX, height * 0.78, Graphics.FONT_XTINY, _statusText, Graphics.TEXT_JUSTIFY_CENTER);
    }
}