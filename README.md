# Weather station: Processing dashboard

Desktop dashboard for a small weather station, written in [Processing](https://processing.org) (interface in French). It shows temperature, humidity and light live, with an 80-point history graph for each, and displays the rain prediction sent by the board.

## Run it

1. Install Processing and open `station_meteo.pde` (keep the folder named `station_meteo`).
2. Connect the board over USB. The sketch opens the first serial port at 9600 baud; if yours is another one, change the index in `Serial.list()[0]`.
3. Press Run. If the serial port cannot be opened, the dashboard switches to simulated values.

## Serial format

The board sends one JSON object per line:

```json
{"temperature": 24.5, "humidity": 61, "light": 480, "prediction": 0}
```

`prediction` is optional: `1` means rain, `0` means no rain. The prediction is computed on the board, and its firmware and model are not included here.

## Author

Ibtissame Abdoussi, engineering student in embedded systems, IoT and robotics (ENSA Oujda, GSEIR). Lab work (TP5).
