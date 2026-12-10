// This is a generated file - do not edit.
//
// Generated from common/v1/admin.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

import 'admin.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'admin.pbenum.dart';

/// ProbeResult is what a wizard's check RPC returns.
class ProbeResult extends $pb.GeneratedMessage {
  factory ProbeResult({
    ProbeResult_State? state,
    $core.String? message,
  }) {
    final result = ProbeResult._();
    if (state != null) result.state = state;
    if (message != null) result.message = message;
    return result;
  }

  ProbeResult._();

  factory ProbeResult.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProbeResult()..mergeFromBuffer(data, registry);
  factory ProbeResult.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProbeResult()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ProbeResult',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'common.v1'),
      createEmptyInstance: ProbeResult.$_createMessage)
    ..aE<ProbeResult_State>(1, _omitFieldNames ? '' : 'state',
        enumValues: ProbeResult_State.values)
    ..aOS(2, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProbeResult clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProbeResult copyWith(void Function(ProbeResult) updates) =>
      super.copyWith((message) => updates(message as ProbeResult))
          as ProbeResult;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ProbeResult() / ProbeResult.new instead')
  static ProbeResult create() => ProbeResult._();
  static $pb.GeneratedMessage $_createMessage() => ProbeResult._();
  @$core.override
  ProbeResult createEmptyInstance() => ProbeResult._();
  @$core.pragma('dart2js:noInline')
  static ProbeResult getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ProbeResult>(
          ProbeResult.$_createMessage);
  static ProbeResult? _defaultInstance;

  @$pb.TagNumber(1)
  ProbeResult_State get state => $_getN(0);
  @$pb.TagNumber(1)
  set state(ProbeResult_State value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasState() => $_has(0);
  @$pb.TagNumber(1)
  void clearState() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get message => $_getSZ(1);
  @$pb.TagNumber(2)
  set message($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMessage() => $_has(1);
  @$pb.TagNumber(2)
  void clearMessage() => $_clearField(2);
}

/// Rpc points at a Connect procedure the widget may call.
class Rpc extends $pb.GeneratedMessage {
  factory Rpc({
    $core.String? procedure,
    $core.String? label,
    $core.bool? reauth,
  }) {
    final result = Rpc._();
    if (procedure != null) result.procedure = procedure;
    if (label != null) result.label = label;
    if (reauth != null) result.reauth = reauth;
    return result;
  }

  Rpc._();

  factory Rpc.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Rpc()..mergeFromBuffer(data, registry);
  factory Rpc.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Rpc()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Rpc',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'common.v1'),
      createEmptyInstance: Rpc.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'procedure')
    ..aOS(2, _omitFieldNames ? '' : 'label')
    ..aOB(3, _omitFieldNames ? '' : 'reauth')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Rpc clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Rpc copyWith(void Function(Rpc) updates) =>
      super.copyWith((message) => updates(message as Rpc)) as Rpc;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Rpc() / Rpc.new instead')
  static Rpc create() => Rpc._();
  static $pb.GeneratedMessage $_createMessage() => Rpc._();
  @$core.override
  Rpc createEmptyInstance() => Rpc._();
  @$core.pragma('dart2js:noInline')
  static Rpc getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Rpc>(Rpc.$_createMessage);
  static Rpc? _defaultInstance;

  /// Full procedure, e.g. "/checkout.v1.CheckoutService/UpdatePartitionMethods".
  @$pb.TagNumber(1)
  $core.String get procedure => $_getSZ(0);
  @$pb.TagNumber(1)
  set procedure($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasProcedure() => $_has(0);
  @$pb.TagNumber(1)
  void clearProcedure() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get label => $_getSZ(1);
  @$pb.TagNumber(2)
  set label($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLabel() => $_has(1);
  @$pb.TagNumber(2)
  void clearLabel() => $_clearField(2);

  /// Sensitive action: requires a fresh login.
  @$pb.TagNumber(3)
  $core.bool get reauth => $_getBF(2);
  @$pb.TagNumber(3)
  set reauth($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasReauth() => $_has(2);
  @$pb.TagNumber(3)
  void clearReauth() => $_clearField(3);
}

/// Field is one input of a step.
class Field extends $pb.GeneratedMessage {
  factory Field({
    $core.String? path,
    FieldType? type,
    $core.bool? required,
    $core.String? pattern,
    $core.Iterable<$core.String>? options,
    $core.String? help,
  }) {
    final result = Field._();
    if (path != null) result.path = path;
    if (type != null) result.type = type;
    if (required != null) result.required = required;
    if (pattern != null) result.pattern = pattern;
    if (options != null) result.options.addAll(options);
    if (help != null) result.help = help;
    return result;
  }

  Field._();

  factory Field.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Field()..mergeFromBuffer(data, registry);
  factory Field.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Field()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Field',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'common.v1'),
      createEmptyInstance: Field.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'path')
    ..aE<FieldType>(2, _omitFieldNames ? '' : 'type',
        enumValues: FieldType.values)
    ..aOB(3, _omitFieldNames ? '' : 'required')
    ..aOS(4, _omitFieldNames ? '' : 'pattern')
    ..pPS(5, _omitFieldNames ? '' : 'options')
    ..aOS(6, _omitFieldNames ? '' : 'help')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Field clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Field copyWith(void Function(Field) updates) =>
      super.copyWith((message) => updates(message as Field)) as Field;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Field() / Field.new instead')
  static Field create() => Field._();
  static $pb.GeneratedMessage $_createMessage() => Field._();
  @$core.override
  Field createEmptyInstance() => Field._();
  @$core.pragma('dart2js:noInline')
  static Field getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Field>(Field.$_createMessage);
  static Field? _defaultInstance;

  /// JSON path in the request.
  @$pb.TagNumber(1)
  $core.String get path => $_getSZ(0);
  @$pb.TagNumber(1)
  set path($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearPath() => $_clearField(1);

  @$pb.TagNumber(2)
  FieldType get type => $_getN(1);
  @$pb.TagNumber(2)
  set type(FieldType value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasType() => $_has(1);
  @$pb.TagNumber(2)
  void clearType() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get required => $_getBF(2);
  @$pb.TagNumber(3)
  set required($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRequired() => $_has(2);
  @$pb.TagNumber(3)
  void clearRequired() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get pattern => $_getSZ(3);
  @$pb.TagNumber(4)
  set pattern($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPattern() => $_has(3);
  @$pb.TagNumber(4)
  void clearPattern() => $_clearField(4);

  /// Allowed values for ENUM and ORDERED_LIST.
  @$pb.TagNumber(5)
  $pb.PbList<$core.String> get options => $_getList(4);

  @$pb.TagNumber(6)
  $core.String get help => $_getSZ(5);
  @$pb.TagNumber(6)
  set help($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasHelp() => $_has(5);
  @$pb.TagNumber(6)
  void clearHelp() => $_clearField(6);
}

/// Step is one screen of a wizard.
class Step extends $pb.GeneratedMessage {
  factory Step({
    $core.String? id,
    $core.String? title,
    Rpc? load,
    Rpc? save,
    $core.Iterable<Rpc>? actions,
    $core.Iterable<Field>? fields,
  }) {
    final result = Step._();
    if (id != null) result.id = id;
    if (title != null) result.title = title;
    if (load != null) result.load = load;
    if (save != null) result.save = save;
    if (actions != null) result.actions.addAll(actions);
    if (fields != null) result.fields.addAll(fields);
    return result;
  }

  Step._();

  factory Step.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Step()..mergeFromBuffer(data, registry);
  factory Step.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Step()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Step',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'common.v1'),
      createEmptyInstance: Step.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..aOM<Rpc>(3, _omitFieldNames ? '' : 'load',
        subBuilder: Rpc.$_createMessage)
    ..aOM<Rpc>(4, _omitFieldNames ? '' : 'save',
        subBuilder: Rpc.$_createMessage)
    ..pPM<Rpc>(5, _omitFieldNames ? '' : 'actions',
        subBuilder: Rpc.$_createMessage)
    ..pPM<Field>(6, _omitFieldNames ? '' : 'fields',
        subBuilder: Field.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Step clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Step copyWith(void Function(Step) updates) =>
      super.copyWith((message) => updates(message as Step)) as Step;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Step() / Step.new instead')
  static Step create() => Step._();
  static $pb.GeneratedMessage $_createMessage() => Step._();
  @$core.override
  Step createEmptyInstance() => Step._();
  @$core.pragma('dart2js:noInline')
  static Step getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Step>(Step.$_createMessage);
  static Step? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  /// Current values; secrets come back as metadata only.
  @$pb.TagNumber(3)
  Rpc get load => $_getN(2);
  @$pb.TagNumber(3)
  set load(Rpc value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasLoad() => $_has(2);
  @$pb.TagNumber(3)
  void clearLoad() => $_clearField(3);
  @$pb.TagNumber(3)
  Rpc ensureLoad() => $_ensure(2);

  @$pb.TagNumber(4)
  Rpc get save => $_getN(3);
  @$pb.TagNumber(4)
  set save(Rpc value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasSave() => $_has(3);
  @$pb.TagNumber(4)
  void clearSave() => $_clearField(4);
  @$pb.TagNumber(4)
  Rpc ensureSave() => $_ensure(3);

  /// Extra actions such as "Verify", "Send test", "Test charge".
  @$pb.TagNumber(5)
  $pb.PbList<Rpc> get actions => $_getList(4);

  @$pb.TagNumber(6)
  $pb.PbList<Field> get fields => $_getList(5);
}

/// Wizard is a guided configuration flow owned by a service.
class Wizard extends $pb.GeneratedMessage {
  factory Wizard({
    $core.String? id,
    $core.String? title,
    Scope? scope,
    Rpc? check_4,
    $core.Iterable<Step>? steps,
    $core.String? section,
  }) {
    final result = Wizard._();
    if (id != null) result.id = id;
    if (title != null) result.title = title;
    if (scope != null) result.scope = scope;
    if (check_4 != null) result.check_4 = check_4;
    if (steps != null) result.steps.addAll(steps);
    if (section != null) result.section = section;
    return result;
  }

  Wizard._();

  factory Wizard.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Wizard()..mergeFromBuffer(data, registry);
  factory Wizard.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Wizard()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Wizard',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'common.v1'),
      createEmptyInstance: Wizard.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..aE<Scope>(3, _omitFieldNames ? '' : 'scope', enumValues: Scope.values)
    ..aOM<Rpc>(4, _omitFieldNames ? '' : 'check',
        subBuilder: Rpc.$_createMessage)
    ..pPM<Step>(5, _omitFieldNames ? '' : 'steps',
        subBuilder: Step.$_createMessage)
    ..aOS(6, _omitFieldNames ? '' : 'section')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Wizard clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Wizard copyWith(void Function(Wizard) updates) =>
      super.copyWith((message) => updates(message as Wizard)) as Wizard;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Wizard() / Wizard.new instead')
  static Wizard create() => Wizard._();
  static $pb.GeneratedMessage $_createMessage() => Wizard._();
  @$core.override
  Wizard createEmptyInstance() => Wizard._();
  @$core.pragma('dart2js:noInline')
  static Wizard getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Wizard>(Wizard.$_createMessage);
  static Wizard? _defaultInstance;

  /// Stable identifier.
  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  Scope get scope => $_getN(2);
  @$pb.TagNumber(3)
  set scope(Scope value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasScope() => $_has(2);
  @$pb.TagNumber(3)
  void clearScope() => $_clearField(3);

  /// Returns a ProbeResult.
  @$pb.TagNumber(4)
  Rpc get check_4 => $_getN(3);
  @$pb.TagNumber(4)
  set check_4(Rpc value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasCheck_4() => $_has(3);
  @$pb.TagNumber(4)
  void clearCheck_4() => $_clearField(4);
  @$pb.TagNumber(4)
  Rpc ensureCheck_4() => $_ensure(3);

  @$pb.TagNumber(5)
  $pb.PbList<Step> get steps => $_getList(4);

  /// Section groups the wizard in the admin panel. Well-known values are
  /// "general", "members", "authentication", "payments", "notifications" and
  /// "other". Unknown values are shown under "Other settings". Optional; an
  /// empty value is treated as "other".
  @$pb.TagNumber(6)
  $core.String get section => $_getSZ(5);
  @$pb.TagNumber(6)
  set section($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasSection() => $_has(5);
  @$pb.TagNumber(6)
  void clearSection() => $_clearField(6);
}

/// AdminManifest is what a service publishes so the admin widget can render its
/// configuration wizards.
class AdminManifest extends $pb.GeneratedMessage {
  factory AdminManifest({
    $core.int? schemaVersion,
    $core.String? service,
    $core.String? audiencePath,
    $core.Iterable<Wizard>? wizards,
  }) {
    final result = AdminManifest._();
    if (schemaVersion != null) result.schemaVersion = schemaVersion;
    if (service != null) result.service = service;
    if (audiencePath != null) result.audiencePath = audiencePath;
    if (wizards != null) result.wizards.addAll(wizards);
    return result;
  }

  AdminManifest._();

  factory AdminManifest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminManifest()..mergeFromBuffer(data, registry);
  factory AdminManifest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AdminManifest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdminManifest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'common.v1'),
      createEmptyInstance: AdminManifest.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'schemaVersion',
        fieldType: $pb.PbFieldType.OU3)
    ..aOS(2, _omitFieldNames ? '' : 'service')
    ..aOS(3, _omitFieldNames ? '' : 'audiencePath')
    ..pPM<Wizard>(4, _omitFieldNames ? '' : 'wizards',
        subBuilder: Wizard.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminManifest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminManifest copyWith(void Function(AdminManifest) updates) =>
      super.copyWith((message) => updates(message as AdminManifest))
          as AdminManifest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AdminManifest() / AdminManifest.new instead')
  static AdminManifest create() => AdminManifest._();
  static $pb.GeneratedMessage $_createMessage() => AdminManifest._();
  @$core.override
  AdminManifest createEmptyInstance() => AdminManifest._();
  @$core.pragma('dart2js:noInline')
  static AdminManifest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AdminManifest>(
          AdminManifest.$_createMessage);
  static AdminManifest? _defaultInstance;

  /// Manifest schema version. 0 is invalid; the current version is 1. The
  /// widget refuses manifests whose version is higher than the one it knows.
  @$pb.TagNumber(1)
  $core.int get schemaVersion => $_getIZ(0);
  @$pb.TagNumber(1)
  set schemaVersion($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSchemaVersion() => $_has(0);
  @$pb.TagNumber(1)
  void clearSchemaVersion() => $_clearField(1);

  /// Equals the service's permission namespace.
  @$pb.TagNumber(2)
  $core.String get service => $_getSZ(1);
  @$pb.TagNumber(2)
  set service($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasService() => $_has(1);
  @$pb.TagNumber(2)
  void clearService() => $_clearField(2);

  /// Audience path of the service, e.g. "/checkout".
  @$pb.TagNumber(3)
  $core.String get audiencePath => $_getSZ(2);
  @$pb.TagNumber(3)
  set audiencePath($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAudiencePath() => $_has(2);
  @$pb.TagNumber(3)
  void clearAudiencePath() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<Wizard> get wizards => $_getList(3);
}

class Admin {
  static final adminManifest = $pb.Extension<AdminManifest>(
      _omitMessageNames ? '' : 'google.protobuf.ServiceOptions',
      _omitFieldNames ? '' : 'adminManifest',
      50001,
      $pb.PbFieldType.OM,
      defaultOrMaker: AdminManifest.getDefault,
      subBuilder: AdminManifest.$_createMessage);
  static void registerAllExtensions($pb.ExtensionRegistry registry) {
    registry.add(adminManifest);
  }
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
