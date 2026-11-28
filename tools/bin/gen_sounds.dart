// Generates the LAB sound effects as small mono WAV files (§12: short, clean).
// Procedural and seeded, so the files are reproducible and carry no licence.
//
//   dart run chemomat_tools:gen_sounds [out-dir]
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const rate = 22050;

void main(List<String> args) {
  final out = args.isNotEmpty ? args.first : 'app/assets/audio';
  Directory(out).createSync(recursive: true);
  final sounds = <String, List<double>>{
    'fizz': fizz(),
    'bubble': bubble(),
    'bang': bang(),
    'hiss': hiss(),
    'clink': clink(),
    'pour': pour(),
    'ding': ding(),
    'whoosh': whoosh(),
    'alarm': alarm(),
  };
  sounds.forEach((name, samples) {
    File('$out/$name.wav').writeAsBytesSync(wav(samples));
    stdout.writeln('$out/$name.wav ${(samples.length / rate).toStringAsFixed(2)} s');
  });
}

List<double> gen(double seconds, double Function(double t, int i) f) =>
    List.generate((seconds * rate).round(), (i) => f(i / rate, i));

double env(double t, double attack, double length) =>
    t < attack ? t / attack : max(0, 1 - (t - attack) / (length - attack));

/// One-pole low-pass over white noise.
List<double> noise(double seconds, double cutoff, int seed) {
  final r = Random(seed);
  final a = exp(-2 * pi * cutoff / rate);
  var y = 0.0;
  return gen(seconds, (_, _) => y = (1 - a) * (r.nextDouble() * 2 - 1) + a * y);
}

List<double> fizz() {
  final n = noise(1.6, 6000, 1);
  final r = Random(2);
  return [
    for (var i = 0; i < n.length; i++)
      n[i] * env(i / rate, 0.05, 1.6) * (0.6 + 0.4 * r.nextDouble()) * 1.6,
  ];
}

List<double> bubble() => gen(0.12, (t, _) {
  final f = 400 + 1800 * t / 0.12;
  return sin(2 * pi * f * t) * env(t, 0.005, 0.12) * 0.6;
});

List<double> bang() {
  final n = noise(0.6, 2500, 3);
  return [
    for (var i = 0; i < n.length; i++)
      (n[i] * 2.2 + sin(2 * pi * 70 * i / rate) * 0.6) * pow(1 - i / n.length, 3),
  ];
}

List<double> hiss() {
  final n = noise(1.0, 9000, 4);
  return [for (var i = 0; i < n.length; i++) n[i] * env(i / rate, 0.1, 1.0) * 1.2];
}

List<double> clink() => gen(0.5, (t, _) {
  final e = exp(-t * 9);
  return (sin(2 * pi * 2600 * t) * 0.5 + sin(2 * pi * 3900 * t) * 0.3) * e * 0.6;
});

List<double> pour() {
  final n = noise(1.2, 1800, 5);
  return [
    for (var i = 0; i < n.length; i++)
      n[i] * env(i / rate, 0.15, 1.2) * (0.7 + 0.3 * sin(2 * pi * 7 * i / rate)) * 2,
  ];
}

List<double> ding() => gen(1.0, (t, _) {
  final e = exp(-t * 4);
  return (sin(2 * pi * 880 * t) * 0.5 + sin(2 * pi * 1320 * t) * 0.25) * e * 0.6;
});

List<double> whoosh() {
  final n = noise(0.7, 1200, 6);
  return [for (var i = 0; i < n.length; i++) n[i] * sin(pi * i / n.length) * 2.4];
}

List<double> alarm() => gen(1.2, (t, _) {
  final f = (t * 4).floor().isEven ? 740.0 : 560.0;
  return sin(2 * pi * f * t).sign * 0.18 * env(t, 0.01, 1.2);
});

Uint8List wav(List<double> samples) {
  final data = ByteData(44 + samples.length * 2);
  void str(int o, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, rate, Endian.little);
  data.setUint32(28, rate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(44 + i * 2, (samples[i].clamp(-1.0, 1.0) * 32000).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}
