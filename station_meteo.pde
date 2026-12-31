import processing.serial.*;

Serial port;

// ─── Données capteurs ───────────────────────────────────────────────
int HISTORY = 80;
float[] tempData    = new float[HISTORY];
float[] humData     = new float[HISTORY];
float[] lightData   = new float[HISTORY];

float temperature   = 0;
float humidity      = 0;
float light         = 0;
int   prediction    = -1;   // -1=inconnu, 0=Non Pluvieux, 1=Pluvieux

boolean connected   = false;
String  statusMsg   = "En attente de données...";
int     lastUpdate  = 0;

// ─── Palette ────────────────────────────────────────────────────────
color BG         = color(12, 18, 30);
color PANEL      = color(20, 30, 50);
color BORDER     = color(35, 55, 90);
color ACCENT_T   = color(255, 120,  60);   // orange  → température
color ACCENT_H   = color( 60, 180, 255);   // bleu    → humidité
color ACCENT_L   = color(255, 220,  50);   // jaune   → lumière
color RAIN_YES   = color( 60, 140, 255);
color RAIN_NO    = color(255, 170,  50);
color TEXT_MAIN  = color(220, 230, 245);
color TEXT_DIM   = color(100, 130, 170);
color GRID_LINE  = color(35, 55, 90);

// ─── Layout ─────────────────────────────────────────────────────────
int W = 1100, H = 680;
int HEADER_H = 70;
int CARD_H   = 90;
int GRAPH_H  = 150;
int PAD      = 18;

// Zones des 3 cartes valeurs
int[] cardX = new int[3];
int cardY, cardW;

// Zones des 3 graphes
int graphX, graphY, graphW;

// Zone prédiction
int predX, predY, predW, predH;

void setup() {
  size(1100, 680);
  smooth(4);
  textFont(createFont("Consolas", 13));

  cardW = (W - 4 * PAD) / 3;
  cardY = HEADER_H + PAD;
  for (int i = 0; i < 3; i++) cardX[i] = PAD + i * (cardW + PAD);

  graphX = PAD;
  graphY = cardY + CARD_H + PAD;
  graphW = (int)(W * 0.63f) - PAD;

  predX = graphX + graphW + PAD;
  predY = cardY + CARD_H + PAD;
  predW = W - predX - PAD;
  predH = GRAPH_H * 3 + PAD * 2;

  // Init tableaux à 0
  for (int i = 0; i < HISTORY; i++) {
    tempData[i]  = 0;
    humData[i]   = 0;
    lightData[i] = 0;
  }

  // Ouvrir le port série (ajuster COM3 / "/dev/ttyUSB0" selon votre OS)
  try {
    printArray(Serial.list());
    String portName = Serial.list()[0];   // ← changer l'index si nécessaire
    port = new Serial(this, portName, 9600);
    port.bufferUntil('\n');
    connected = true;
    statusMsg = "Connecté sur " + portName;
  } catch (Exception e) {
    statusMsg = "Port série non trouvé – simulation active";
    simulateData();
  }
}

// ─── Simulation si pas de port disponible ───────────────────────────
void simulateData() {
  float t = 22 + random(-5, 15);
  float h = 55 + random(-20, 40);
  float l = 400 + random(-300, 600);
  pushData(t, h, l);
  prediction = (h > 75 && l < 300) ? 1 : 0;
  lastUpdate = millis();
}

void pushData(float t, float h, float l) {
  temperature = t;
  humidity    = h;
  light       = l;
  for (int i = 0; i < HISTORY - 1; i++) {
    tempData[i]  = tempData[i + 1];
    humData[i]   = humData[i + 1];
    lightData[i] = lightData[i + 1];
  }
  tempData[HISTORY - 1]  = t;
  humData[HISTORY - 1]   = h;
  lightData[HISTORY - 1] = l;
}

// ─── Réception série ────────────────────────────────────────────────
void serialEvent(Serial p) {
  String raw = p.readStringUntil('\n');
  if (raw == null) return;
  raw = trim(raw);
  try {
    JSONObject d = JSONObject.parse(raw);
    float t = d.getFloat("temperature");
    float h = d.getFloat("humidity");
    float l = d.getFloat("light");
    pushData(t, h, l);
    if (d.hasKey("prediction")) prediction = d.getInt("prediction");
    lastUpdate = millis();
    statusMsg  = "Dernière mise à jour : " + nf(second(), 2) + "s";
  } catch (Exception e) {
    // ignore trames corrompues
  }
}

// ─── Draw ────────────────────────────────────────────────────────────
void draw() {
  background(BG);

  // Simulation auto si pas de port
  if (!connected && frameCount % 90 == 0) simulateData();

  drawHeader();
  drawValueCard(0, "TEMPÉRATURE", temperature, "°C",   ACCENT_T, -10, 50);
  drawValueCard(1, "HUMIDITÉ",    humidity,    "%",    ACCENT_H,   0, 100);
  drawValueCard(2, "LUMIÈRE",     light,       " lux", ACCENT_L,   0, 1023);
  drawGraph(0, "Température (°C)", tempData,  ACCENT_T, -10, 50);
  drawGraph(1, "Humidité (%)",     humData,   ACCENT_H,   0, 100);
  drawGraph(2, "Lumière (lux)",    lightData, ACCENT_L,   0, 1023);
  drawPrediction();
  drawStatusBar();
}

// ─── En-tête ─────────────────────────────────────────────────────────
void drawHeader() {
  fill(PANEL);
  noStroke();
  rect(0, 0, W, HEADER_H);
  stroke(BORDER);
  strokeWeight(1);
  line(0, HEADER_H, W, HEADER_H);

  fill(TEXT_MAIN);
  textSize(22);
  textAlign(LEFT, CENTER);
  text("🌦  Station Météo – Prédiction de Pluie", PAD + 8, HEADER_H / 2);

  // Indicateur connexion
  fill(connected ? color(80, 220, 120) : color(255, 100, 80));
  noStroke();
  ellipse(W - PAD - 6, HEADER_H / 2, 12, 12);
  fill(TEXT_DIM);
  textSize(12);
  textAlign(RIGHT, CENTER);
  text(connected ? "SÉRIE CONNECTÉE" : "SIMULATION", W - PAD - 22, HEADER_H / 2);
}

// ─── Carte valeur ────────────────────────────────────────────────────
void drawValueCard(int idx, String label, float val, String unit, color accent, float vMin, float vMax) {
  int x = cardX[idx];
  int y = cardY;

  fill(PANEL);
  stroke(BORDER);
  strokeWeight(1);
  rect(x, y, cardW, CARD_H, 8);

  // Barre de progression en bas
  float ratio = constrain(map(val, vMin, vMax, 0, 1), 0, 1);
  noStroke();
  fill(accent, 40);
  rect(x + 1, y + CARD_H - 8, cardW - 2, 7, 0, 0, 8, 8);
  fill(accent);
  rect(x + 1, y + CARD_H - 8, (cardW - 2) * ratio, 7, 0, 0, 8, 8);

  fill(TEXT_DIM);
  textSize(11);
  textAlign(LEFT, TOP);
  text(label, x + 12, y + 10);

  fill(accent);
  textSize(28);
  textAlign(LEFT, BOTTOM);
  text(nf(val, 1, 1), x + 12, y + CARD_H - 14);

  fill(TEXT_DIM);
  textSize(13);
  textAlign(LEFT, BOTTOM);
  text(unit, x + 12 + textWidth(nf(val, 1, 1)) + 3, y + CARD_H - 14);
}

// ─── Graphe ──────────────────────────────────────────────────────────
void drawGraph(int idx, String label, float[] data, color accent, float vMin, float vMax) {
  int x = graphX;
  int y = graphY + idx * (GRAPH_H + PAD);
  int w = graphW;
  int h = GRAPH_H;
  int pad = 40;

  // Fond
  fill(PANEL);
  stroke(BORDER);
  strokeWeight(1);
  rect(x, y, w, h, 6);

  // Titre
  fill(accent);
  textSize(11);
  textAlign(LEFT, TOP);
  text(label, x + 8, y + 6);

  // Grille
  int gridLines = 4;
  for (int g = 0; g <= gridLines; g++) {
    float gy = map(g, 0, gridLines, y + h - 10, y + pad);
    stroke(GRID_LINE);
    strokeWeight(0.5);
    line(x + 38, gy, x + w - 6, gy);
    float gVal = map(g, 0, gridLines, vMin, vMax);
    fill(TEXT_DIM);
    textSize(9);
    textAlign(RIGHT, CENTER);
    text(nf(gVal, 1, 0), x + 36, gy);
  }

  // Aire remplie sous la courbe
  noStroke();
  beginShape();
  fill(accent, 30);
  vertex(x + 40, y + h - 10);
  for (int i = 0; i < HISTORY; i++) {
    float px = map(i, 0, HISTORY - 1, x + 40, x + w - 6);
    float py = map(data[i], vMin, vMax, y + h - 10, y + pad);
    py = constrain(py, y + pad, y + h - 10);
    vertex(px, py);
  }
  vertex(x + w - 6, y + h - 10);
  endShape(CLOSE);

  // Ligne de courbe
  stroke(accent);
  strokeWeight(2);
  noFill();
  beginShape();
  for (int i = 0; i < HISTORY; i++) {
    float px = map(i, 0, HISTORY - 1, x + 40, x + w - 6);
    float py = map(data[i], vMin, vMax, y + h - 10, y + pad);
    py = constrain(py, y + pad, y + h - 10);
    vertex(px, py);
  }
  endShape();

  // Point courant
  float lx = x + w - 6;
  float ly = map(data[HISTORY - 1], vMin, vMax, y + h - 10, y + pad);
  ly = constrain(ly, y + pad, y + h - 10);
  fill(accent);
  noStroke();
  ellipse(lx, ly, 8, 8);
}

// ─── Prédiction ──────────────────────────────────────────────────────
void drawPrediction() {
  int x = predX;
  int y = predY;
  int w = predW;
  int h = predH;

  fill(PANEL);
  stroke(BORDER);
  strokeWeight(1);
  rect(x, y, w, h, 8);

  // Titre section
  fill(TEXT_DIM);
  textSize(11);
  textAlign(CENTER, TOP);
  text("PRÉDICTION ML", x + w / 2, y + 10);

  // Icône météo animée
  int cx = x + w / 2;
  int iconY = y + 85;
  int pulse = (int)(10 * sin(frameCount * 0.04));

  if (prediction == 1) {
    // Nuage + pluie
    drawCloud(cx, iconY, RAIN_YES, pulse);
    // Gouttes
    stroke(RAIN_YES);
    strokeWeight(2.5);
    for (int d = -2; d <= 2; d++) {
      int dx = cx + d * 18;
      int dy = iconY + 36 + (int)(8 * sin(frameCount * 0.08 + d));
      line(dx, dy, dx - 5, dy + 14);
    }
  } else if (prediction == 0) {
    // Soleil
    drawSun(cx, iconY, RAIN_NO, pulse);
  } else {
    // Point d'interrogation
    fill(TEXT_DIM);
    textSize(52);
    textAlign(CENTER, CENTER);
    text("?", cx, iconY);
  }

  // Libellé
  color labelColor = prediction == 1 ? RAIN_YES : (prediction == 0 ? RAIN_NO : TEXT_DIM);
  fill(labelColor);
  textSize(prediction == -1 ? 14 : 22);
  textAlign(CENTER, TOP);
  String predLabel = prediction == 1 ? "PLUVIEUX" : (prediction == 0 ? "NON PLUVIEUX" : "EN ATTENTE");
  text(predLabel, cx, iconY + 62);

  // Séparateur
  stroke(BORDER);
  strokeWeight(1);
  line(x + 12, y + 160, x + w - 12, y + 160);

  // Récapitulatif des conditions
  fill(TEXT_DIM);
  textSize(10);
  textAlign(LEFT, TOP);
  int startY = y + 172;
  int lineH  = 22;
  drawConditionRow(x + 14, startY,           "Température", nf(temperature, 1, 1) + " °C", ACCENT_T);
  drawConditionRow(x + 14, startY + lineH,   "Humidité",    nf(humidity, 1, 1)    + " %",  ACCENT_H);
  drawConditionRow(x + 14, startY + lineH*2, "Lumière",     nf(light, 1, 0)       + " lx", ACCENT_L);

  // Explication règle
  stroke(BORDER);
  line(x + 12, y + 240, x + w - 12, y + 240);
  fill(TEXT_DIM);
  textSize(9);
  textAlign(CENTER, TOP);
  text("Modèle : Decision Tree / XGBoost", cx, y + 248);
  text("Entrées : T°, H%, Lumière", cx, y + 262);
}

void drawConditionRow(int x, int y, String lbl, String val, color accent) {
  fill(TEXT_DIM);
  textSize(10);
  textAlign(LEFT, CENTER);
  text(lbl, x, y + 10);
  fill(accent);
  textAlign(RIGHT, CENTER);
  text(val, predX + predW - 14, y + 10);
}

// ─── Formes météo ────────────────────────────────────────────────────
void drawCloud(int cx, int cy, color c, int pulse) {
  noStroke();
  fill(c, 200);
  ellipse(cx,      cy,      54 + pulse, 40);
  ellipse(cx - 22, cy + 8,  34,         28);
  ellipse(cx + 22, cy + 8,  34,         28);
  ellipse(cx,      cy + 16, 60,         28);
}

void drawSun(int cx, int cy, color c, int pulse) {
  stroke(c);
  strokeWeight(2.5);
  int r = 20 + pulse / 2;
  for (int a = 0; a < 360; a += 45) {
    float rad = radians(a + frameCount * 0.3);
    line(cx + cos(rad) * (r + 4), cy + sin(rad) * (r + 4),
         cx + cos(rad) * (r + 13), cy + sin(rad) * (r + 13));
  }
  fill(c);
  noStroke();
  ellipse(cx, cy, r * 2, r * 2);
}

// ─── Barre de statut ─────────────────────────────────────────────────
void drawStatusBar() {
  int sy = H - 24;
  fill(PANEL);
  noStroke();
  rect(0, sy, W, 24);
  stroke(BORDER);
  strokeWeight(1);
  line(0, sy, W, sy);
  fill(TEXT_DIM);
  textSize(10);
  textAlign(LEFT, CENTER);
  text("  " + statusMsg, 0, sy + 12);
  textAlign(RIGHT, CENTER);
  text("TP5 – ENSA Oujda  |  EMHARRAF Mohamed  ", W, sy + 12);
}
