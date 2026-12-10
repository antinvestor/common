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

/// Scope says who a wizard is for.
///
/// Scope, FieldType and ProbeResult.State values are deliberately unprefixed:
/// their protojson names are part of the admin manifest contract with the admin
/// widget (for example "PARTITION", "SECRET", "COMPLETE"). Do not rename them,
/// and do not reuse these names for values of new enums in common.v1.
/// buf:lint:ignore ENUM_VALUE_PREFIX
class Scope extends $pb.ProtobufEnum {
  static const Scope SCOPE_UNSPECIFIED =
      Scope._(0, _omitEnumNames ? '' : 'SCOPE_UNSPECIFIED');

  /// Root operators only.
  static const Scope PLATFORM = Scope._(1, _omitEnumNames ? '' : 'PLATFORM');

  /// Owners and admins of a partition.
  static const Scope PARTITION = Scope._(2, _omitEnumNames ? '' : 'PARTITION');

  static const $core.List<Scope> values = <Scope>[
    SCOPE_UNSPECIFIED,
    PLATFORM,
    PARTITION,
  ];

  static final $core.List<Scope?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static Scope? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Scope._(super.value, super.name);
}

/// FieldType tells the admin widget which input to render.
/// buf:lint:ignore ENUM_VALUE_PREFIX
class FieldType extends $pb.ProtobufEnum {
  static const FieldType FIELD_TYPE_UNSPECIFIED =
      FieldType._(0, _omitEnumNames ? '' : 'FIELD_TYPE_UNSPECIFIED');
  static const FieldType TEXT = FieldType._(1, _omitEnumNames ? '' : 'TEXT');
  static const FieldType EMAIL = FieldType._(2, _omitEnumNames ? '' : 'EMAIL');
  static const FieldType URL = FieldType._(3, _omitEnumNames ? '' : 'URL');
  static const FieldType COLOUR =
      FieldType._(4, _omitEnumNames ? '' : 'COLOUR');
  static const FieldType LOCALE =
      FieldType._(5, _omitEnumNames ? '' : 'LOCALE');
  static const FieldType CURRENCY =
      FieldType._(6, _omitEnumNames ? '' : 'CURRENCY');
  static const FieldType ENUM = FieldType._(7, _omitEnumNames ? '' : 'ENUM');
  static const FieldType BOOL = FieldType._(8, _omitEnumNames ? '' : 'BOOL');
  static const FieldType NUMBER =
      FieldType._(9, _omitEnumNames ? '' : 'NUMBER');
  static const FieldType SECRET =
      FieldType._(10, _omitEnumNames ? '' : 'SECRET');
  static const FieldType ORDERED_LIST =
      FieldType._(11, _omitEnumNames ? '' : 'ORDERED_LIST');
  static const FieldType CONTACT =
      FieldType._(12, _omitEnumNames ? '' : 'CONTACT');
  static const FieldType TEMPLATE_BODY =
      FieldType._(13, _omitEnumNames ? '' : 'TEMPLATE_BODY');

  static const $core.List<FieldType> values = <FieldType>[
    FIELD_TYPE_UNSPECIFIED,
    TEXT,
    EMAIL,
    URL,
    COLOUR,
    LOCALE,
    CURRENCY,
    ENUM,
    BOOL,
    NUMBER,
    SECRET,
    ORDERED_LIST,
    CONTACT,
    TEMPLATE_BODY,
  ];

  static final $core.List<FieldType?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 13);
  static FieldType? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const FieldType._(super.value, super.name);
}

/// buf:lint:ignore ENUM_VALUE_PREFIX
class ProbeResult_State extends $pb.ProtobufEnum {
  static const ProbeResult_State STATE_UNSPECIFIED =
      ProbeResult_State._(0, _omitEnumNames ? '' : 'STATE_UNSPECIFIED');
  static const ProbeResult_State COMPLETE =
      ProbeResult_State._(1, _omitEnumNames ? '' : 'COMPLETE');
  static const ProbeResult_State INCOMPLETE =
      ProbeResult_State._(2, _omitEnumNames ? '' : 'INCOMPLETE');
  static const ProbeResult_State ERROR =
      ProbeResult_State._(3, _omitEnumNames ? '' : 'ERROR');

  static const $core.List<ProbeResult_State> values = <ProbeResult_State>[
    STATE_UNSPECIFIED,
    COMPLETE,
    INCOMPLETE,
    ERROR,
  ];

  static final $core.List<ProbeResult_State?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static ProbeResult_State? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ProbeResult_State._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
