import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:health/health.dart';

import '../modelos/wearable.dart';
import 'fonte_wearable.dart';

/// Health Connect (Android): lê a frequência cardíaca e as calorias ativas
/// que o relógio sincronizou, depois da sessão (T5.2). Só leitura: o app não
/// grava nada no Health Connect.
class FonteHealthConnect implements FonteWearable {
  final Health _health;
  FonteHealthConnect([Health? health]) : _health = health ?? Health();

  static const _tipos = [HealthDataType.HEART_RATE, HealthDataType.ACTIVE_ENERGY_BURNED];
  Future<void>? _configurado;

  Future<void> _configurar() => _configurado ??= _health.configure();

  @override
  String get id => 'healthConnect';

  @override
  Future<DisponibilidadeWearable> disponibilidade() async {
    if (!Platform.isAndroid) return DisponibilidadeWearable.indisponivel;
    try {
      await _configurar();
      return switch (await _health.getHealthConnectSdkStatus()) {
        HealthConnectSdkStatus.sdkAvailable => DisponibilidadeWearable.disponivel,
        HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired => DisponibilidadeWearable.precisaInstalar,
        _ => DisponibilidadeWearable.indisponivel,
      };
    } on PlatformException {
      return DisponibilidadeWearable.indisponivel;
    }
  }

  @override
  Future<void> instalar() async {
    await _configurar();
    await _health.installHealthConnect();
  }

  @override
  Future<bool> temPermissao() async {
    try {
      await _configurar();
      return await _health.hasPermissions(const [HealthDataType.HEART_RATE]) == true;
    } on PlatformException {
      return false;
    } on UnsupportedError {
      return false;
    }
  }

  @override
  Future<bool> pedirPermissao() async {
    try {
      await _configurar();
      await _health.requestAuthorization(_tipos);
    } on PlatformException {
      return false;
    } on UnsupportedError {
      return false;
    }
    return temPermissao();
  }

  @override
  Future<LeituraFc> ler(DateTime inicio, DateTime fim) async {
    await _configurar();
    if (!await temPermissao()) throw const ErroWearable(TipoErroWearable.semPermissao);
    final List<HealthDataPoint> pontos;
    try {
      pontos = await _health.getHealthDataFromTypes(
        types: const [HealthDataType.HEART_RATE],
        startTime: inicio,
        endTime: fim,
      );
    } on HealthPlatformException catch (e) {
      throw _erro(e);
    } on HealthException catch (e) {
      throw ErroWearable(TipoErroWearable.indisponivel, e.toString());
    } on UnsupportedError catch (e) {
      throw ErroWearable(TipoErroWearable.indisponivel, e.message);
    }
    // O mesmo registro pode vir de novo; a chave é o registro e o instante.
    final vistos = <(String, DateTime)>{};
    final amostras = <AmostraFc>[];
    for (final p in pontos) {
      final valor = p.value;
      if (valor is! NumericHealthValue || !vistos.add((p.uuid, p.dateFrom))) continue;
      amostras.add(AmostraFc(p.dateFrom, valor.numericValue.round()));
    }
    return LeituraFc(amostras, caloriasAtivas: await _calorias(inicio, fim));
  }

  /// Soma do Health Connect, que respeita a prioridade entre os apps e não
  /// conta duas vezes o que o relógio e o celular gravaram. Sem permissão ou
  /// sem dados, null: a FC continua valendo.
  Future<double?> _calorias(DateTime inicio, DateTime fim) async {
    try {
      final intervalos = await _health.getHealthIntervalDataFromTypes(
        types: const [HealthDataType.ACTIVE_ENERGY_BURNED],
        startDate: inicio,
        endDate: fim,
        interval: max(1, fim.difference(inicio).inSeconds),
      );
      final valores = [
        for (final p in intervalos)
          if (p.value is NumericHealthValue) (p.value as NumericHealthValue).numericValue.toDouble(),
      ];
      return valores.isEmpty ? null : valores.reduce((a, b) => a + b);
    } on PlatformException {
      return null;
    } on HealthException {
      return null;
    }
  }

  static ErroWearable _erro(HealthPlatformException e) {
    if (e.isRetryable) return ErroWearable(TipoErroWearable.temporario, e.platformCode);
    if (e.errorCode == HealthErrorCode.permissionDenied) {
      return ErroWearable(TipoErroWearable.semPermissao, e.platformCode);
    }
    return ErroWearable(TipoErroWearable.outro, e.platformCode);
  }
}
