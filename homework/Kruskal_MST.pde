// =====================================================
// Kruskal's Algorithm - Minimum Spanning Tree 시각화
// Processing (Java 모드)
//
// 조작키
//   SPACE : 한 단계 진행
//   A     : 자동 재생 on/off
//   R     : 현재 그래프로 처음부터 다시
//   N     : 랜덤 그래프 새로 생성
//   E     : 예제 그래프 (A~E)
//
// 간선 색상
//   회색   : 아직 검사 안 함
//   주황   : 다음에 검사할 간선
//   초록   : MST에 선택됨
//   빨강   : 사이클 발생 → 제외
// =====================================================

import java.util.*;

// ---------- 간선 ----------
class Edge implements Comparable<Edge> {
  int u, v, w;
  int state = 0; // 0: 미검사, 1: 선택, 2: 제외, 3: 다음 검사 대상

  Edge(int u, int v, int w) {
    this.u = u;
    this.v = v;
    this.w = w;
  }

  // 가중치 오름차순 정렬 기준
  public int compareTo(Edge o) {
    return this.w - o.w;
  }
}

// ---------- Union-Find (서로소 집합) ----------
class UnionFind {
  int[] parent, rank;

  UnionFind(int n) {
    parent = new int[n];
    rank = new int[n];
    for (int i = 0; i < n; i++) parent[i] = i;
  }

  // 경로 압축
  int find(int x) {
    if (parent[x] != x) parent[x] = find(parent[x]);
    return parent[x];
  }

  // 랭크 기반 합치기. 이미 같은 집합이면 false (= 사이클)
  boolean union(int a, int b) {
    int ra = find(a), rb = find(b);
    if (ra == rb) return false;
    if (rank[ra] < rank[rb]) parent[ra] = rb;
    else if (rank[ra] > rank[rb]) parent[rb] = ra;
    else {
      parent[rb] = ra;
      rank[ra]++;
    }
    return true;
  }
}

// ---------- 전역 상태 ----------
int V;
PVector[] pos;
String[] labels;
ArrayList<Edge> edges = new ArrayList<Edge>();
UnionFind uf;

int idx;            // 다음에 검사할 간선 인덱스 (정렬된 순서)
int selectedCount;  // 선택된 간선 수
int totalWeight;    // MST 가중치 합
boolean done;
boolean autoPlay = false;
int lastStep = 0;
int STEP_INTERVAL = 700; // 자동 재생 간격 (ms)

final int GRAPH_W = 640;
final int NODE_R = 36;

void setup() {
  size(1000, 600);
  textAlign(CENTER, CENTER);
  loadExampleGraph();
}

void draw() {
  background(250);

  if (autoPlay && !done && millis() - lastStep > STEP_INTERVAL) {
    step();
    lastStep = millis();
  }

  drawEdges();
  drawNodes();
  drawPanel();
}

// ---------- 알고리즘 한 단계 ----------
void step() {
  if (done) return;

  Edge e = edges.get(idx);
  if (uf.union(e.u, e.v)) {
    e.state = 1;
    selectedCount++;
    totalWeight += e.w;
    println("선택: " + labels[e.u] + "-" + labels[e.v] + " (" + e.w + ")");
  } else {
    e.state = 2;
    println("제외(사이클): " + labels[e.u] + "-" + labels[e.v] + " (" + e.w + ")");
  }
  idx++;

  if (selectedCount == V - 1 || idx >= edges.size()) {
    done = true;
    // 남은 간선은 검사할 필요 없음
    if (selectedCount == V - 1) println("완료! MST 총 가중치 = " + totalWeight);
    else println("그래프가 연결되어 있지 않아 MST를 만들 수 없음");
  } else {
    edges.get(idx).state = 3;
  }
}

// ---------- 초기화 ----------
void resetAlgorithm() {
  Collections.sort(edges); // 1단계: 가중치 오름차순 정렬
  for (Edge e : edges) e.state = 0;
  uf = new UnionFind(V);
  idx = 0;
  selectedCount = 0;
  totalWeight = 0;
  done = edges.isEmpty();
  if (!done) edges.get(0).state = 3;
  println("---- 시작 ----");
}

void makeLabels() {
  labels = new String[V];
  for (int i = 0; i < V; i++) labels[i] = str(char('A' + i));
}

// 앞서 설명한 예제: A-B(1), B-C(2), A-C(3), C-D(4), B-D(5), D-E(6), C-E(7)
void loadExampleGraph() {
  V = 5;
  makeLabels();
  pos = new PVector[] {
    new PVector(120, 150), // A
    new PVector(320, 90),  // B
    new PVector(260, 330), // C
    new PVector(500, 250), // D
    new PVector(470, 480)  // E
  };
  edges.clear();
  edges.add(new Edge(0, 1, 1));
  edges.add(new Edge(1, 2, 2));
  edges.add(new Edge(0, 2, 3));
  edges.add(new Edge(2, 3, 4));
  edges.add(new Edge(1, 3, 5));
  edges.add(new Edge(3, 4, 6));
  edges.add(new Edge(2, 4, 7));
  resetAlgorithm();
}

// 랜덤 연결 그래프
void loadRandomGraph() {
  V = 8;
  makeLabels();
  pos = new PVector[V];

  // 노드가 겹치지 않게 배치
  for (int i = 0; i < V; i++) {
    PVector p;
    boolean ok;
    int tries = 0;
    do {
      p = new PVector(random(60, GRAPH_W - 60), random(60, height - 60));
      ok = true;
      for (int j = 0; j < i; j++) {
        if (PVector.dist(p, pos[j]) < 110) { ok = false; break; }
      }
      tries++;
    } while (!ok && tries < 500);
    pos[i] = p;
  }

  boolean[][] adj = new boolean[V][V];
  edges.clear();

  // 연결성 보장: 각 노드를 이전 노드 중 하나와 연결
  for (int i = 1; i < V; i++) {
    int j = int(random(i));
    addEdge(adj, i, j);
  }
  // 추가 간선
  for (int i = 0; i < V; i++) {
    for (int j = i + 1; j < V; j++) {
      if (!adj[i][j] && random(1) < 0.3) addEdge(adj, i, j);
    }
  }
  resetAlgorithm();
}

void addEdge(boolean[][] adj, int a, int b) {
  adj[a][b] = adj[b][a] = true;
  edges.add(new Edge(a, b, int(random(1, 21))));
}

// ---------- 그리기 ----------
void drawEdges() {
  for (Edge e : edges) {
    PVector a = pos[e.u], b = pos[e.v];

    switch (e.state) {
      case 1:  stroke(40, 170, 80);  strokeWeight(5); break;
      case 2:  stroke(220, 60, 60);  strokeWeight(2); break;
      case 3:  stroke(255, 150, 0);  strokeWeight(5); break;
      default: stroke(190);          strokeWeight(2);
    }
    line(a.x, a.y, b.x, b.y);

    // 가중치 라벨
    float mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2;
    noStroke();
    fill(255);
    rectMode(CENTER);
    rect(mx, my, 26, 20, 4);
    fill(40);
    textSize(13);
    text(e.w, mx, my - 1);
  }
}

void drawNodes() {
  for (int i = 0; i < V; i++) {
    stroke(60);
    strokeWeight(2);
    // 같은 집합(Union-Find 루트)끼리 같은 색
    colorMode(HSB, 360, 100, 100);
    fill((uf.find(i) * 47) % 360, 35, 100);
    colorMode(RGB, 255);
    ellipse(pos[i].x, pos[i].y, NODE_R, NODE_R);
    fill(20);
    textSize(16);
    text(labels[i], pos[i].x, pos[i].y - 1);
  }
}

void drawPanel() {
  noStroke();
  fill(235);
  rectMode(CORNER);
  rect(GRAPH_W, 0, width - GRAPH_W, height);

  textAlign(LEFT, TOP);
  fill(20);
  textSize(18);
  text("Kruskal's MST", GRAPH_W + 20, 15);

  textSize(13);
  float y = 50;
  for (int i = 0; i < edges.size() && y < height - 130; i++) {
    Edge e = edges.get(i);
    String status;
    switch (e.state) {
      case 1:  fill(40, 150, 70);  status = "SELECT"; break;
      case 2:  fill(210, 50, 50);  status = "CYCLE";  break;
      case 3:  fill(230, 130, 0);  status = "<- next"; break;
      default: fill(130);          status = "";
    }
    text(nf(i + 1, 2) + ".  " + labels[e.u] + "-" + labels[e.v] + "  w=" + e.w, GRAPH_W + 20, y);
    text(status, GRAPH_W + 200, y);
    y += 19;
  }

  fill(20);
  textSize(14);
  float by = height - 120;
  text("Selected: " + selectedCount + " / " + (V - 1), GRAPH_W + 20, by);
  text("Total weight: " + totalWeight, GRAPH_W + 20, by + 20);
  if (done) {
    fill(selectedCount == V - 1 ? color(40, 150, 70) : color(210, 50, 50));
    text(selectedCount == V - 1 ? "DONE" : "NOT CONNECTED", GRAPH_W + 200, by);
  }

  fill(90);
  textSize(12);
  text("SPACE: step   A: auto " + (autoPlay ? "[ON]" : "[OFF]"), GRAPH_W + 20, by + 50);
  text("R: reset   N: random   E: example", GRAPH_W + 20, by + 68);

  textAlign(CENTER, CENTER);
}

// ---------- 입력 ----------
void keyPressed() {
  if (key == ' ') step();
  else if (key == 'a' || key == 'A') { autoPlay = !autoPlay; lastStep = millis(); }
  else if (key == 'r' || key == 'R') resetAlgorithm();
  else if (key == 'n' || key == 'N') loadRandomGraph();
  else if (key == 'e' || key == 'E') loadExampleGraph();
}
