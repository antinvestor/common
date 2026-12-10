// This is a generated file - do not edit.
//
// Generated from common/v1/admin.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports
// ignore_for_file: unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use scopeDescriptor instead')
const Scope$json = {
  '1': 'Scope',
  '2': [
    {'1': 'SCOPE_UNSPECIFIED', '2': 0},
    {'1': 'PLATFORM', '2': 1},
    {'1': 'PARTITION', '2': 2},
  ],
};

/// Descriptor for `Scope`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List scopeDescriptor = $convert.base64Decode(
    'CgVTY29wZRIVChFTQ09QRV9VTlNQRUNJRklFRBAAEgwKCFBMQVRGT1JNEAESDQoJUEFSVElUSU'
    '9OEAI=');

@$core.Deprecated('Use fieldTypeDescriptor instead')
const FieldType$json = {
  '1': 'FieldType',
  '2': [
    {'1': 'FIELD_TYPE_UNSPECIFIED', '2': 0},
    {'1': 'TEXT', '2': 1},
    {'1': 'EMAIL', '2': 2},
    {'1': 'URL', '2': 3},
    {'1': 'COLOUR', '2': 4},
    {'1': 'LOCALE', '2': 5},
    {'1': 'CURRENCY', '2': 6},
    {'1': 'ENUM', '2': 7},
    {'1': 'BOOL', '2': 8},
    {'1': 'NUMBER', '2': 9},
    {'1': 'SECRET', '2': 10},
    {'1': 'ORDERED_LIST', '2': 11},
    {'1': 'CONTACT', '2': 12},
    {'1': 'TEMPLATE_BODY', '2': 13},
  ],
};

/// Descriptor for `FieldType`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List fieldTypeDescriptor = $convert.base64Decode(
    'CglGaWVsZFR5cGUSGgoWRklFTERfVFlQRV9VTlNQRUNJRklFRBAAEggKBFRFWFQQARIJCgVFTU'
    'FJTBACEgcKA1VSTBADEgoKBkNPTE9VUhAEEgoKBkxPQ0FMRRAFEgwKCENVUlJFTkNZEAYSCAoE'
    'RU5VTRAHEggKBEJPT0wQCBIKCgZOVU1CRVIQCRIKCgZTRUNSRVQQChIQCgxPUkRFUkVEX0xJU1'
    'QQCxILCgdDT05UQUNUEAwSEQoNVEVNUExBVEVfQk9EWRAN');

@$core.Deprecated('Use probeResultDescriptor instead')
const ProbeResult$json = {
  '1': 'ProbeResult',
  '2': [
    {
      '1': 'state',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.common.v1.ProbeResult.State',
      '10': 'state'
    },
    {'1': 'message', '3': 2, '4': 1, '5': 9, '10': 'message'},
  ],
  '4': [ProbeResult_State$json],
};

@$core.Deprecated('Use probeResultDescriptor instead')
const ProbeResult_State$json = {
  '1': 'State',
  '2': [
    {'1': 'STATE_UNSPECIFIED', '2': 0},
    {'1': 'COMPLETE', '2': 1},
    {'1': 'INCOMPLETE', '2': 2},
    {'1': 'ERROR', '2': 3},
  ],
};

/// Descriptor for `ProbeResult`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List probeResultDescriptor = $convert.base64Decode(
    'CgtQcm9iZVJlc3VsdBIyCgVzdGF0ZRgBIAEoDjIcLmNvbW1vbi52MS5Qcm9iZVJlc3VsdC5TdG'
    'F0ZVIFc3RhdGUSGAoHbWVzc2FnZRgCIAEoCVIHbWVzc2FnZSJHCgVTdGF0ZRIVChFTVEFURV9V'
    'TlNQRUNJRklFRBAAEgwKCENPTVBMRVRFEAESDgoKSU5DT01QTEVURRACEgkKBUVSUk9SEAM=');

@$core.Deprecated('Use rpcDescriptor instead')
const Rpc$json = {
  '1': 'Rpc',
  '2': [
    {'1': 'procedure', '3': 1, '4': 1, '5': 9, '10': 'procedure'},
    {'1': 'label', '3': 2, '4': 1, '5': 9, '10': 'label'},
    {'1': 'reauth', '3': 3, '4': 1, '5': 8, '10': 'reauth'},
  ],
};

/// Descriptor for `Rpc`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rpcDescriptor = $convert.base64Decode(
    'CgNScGMSHAoJcHJvY2VkdXJlGAEgASgJUglwcm9jZWR1cmUSFAoFbGFiZWwYAiABKAlSBWxhYm'
    'VsEhYKBnJlYXV0aBgDIAEoCFIGcmVhdXRo');

@$core.Deprecated('Use fieldDescriptor instead')
const Field$json = {
  '1': 'Field',
  '2': [
    {'1': 'path', '3': 1, '4': 1, '5': 9, '10': 'path'},
    {
      '1': 'type',
      '3': 2,
      '4': 1,
      '5': 14,
      '6': '.common.v1.FieldType',
      '10': 'type'
    },
    {'1': 'required', '3': 3, '4': 1, '5': 8, '10': 'required'},
    {'1': 'pattern', '3': 4, '4': 1, '5': 9, '10': 'pattern'},
    {'1': 'options', '3': 5, '4': 3, '5': 9, '10': 'options'},
    {'1': 'help', '3': 6, '4': 1, '5': 9, '10': 'help'},
  ],
};

/// Descriptor for `Field`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List fieldDescriptor = $convert.base64Decode(
    'CgVGaWVsZBISCgRwYXRoGAEgASgJUgRwYXRoEigKBHR5cGUYAiABKA4yFC5jb21tb24udjEuRm'
    'llbGRUeXBlUgR0eXBlEhoKCHJlcXVpcmVkGAMgASgIUghyZXF1aXJlZBIYCgdwYXR0ZXJuGAQg'
    'ASgJUgdwYXR0ZXJuEhgKB29wdGlvbnMYBSADKAlSB29wdGlvbnMSEgoEaGVscBgGIAEoCVIEaG'
    'VscA==');

@$core.Deprecated('Use stepDescriptor instead')
const Step$json = {
  '1': 'Step',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
    {'1': 'load', '3': 3, '4': 1, '5': 11, '6': '.common.v1.Rpc', '10': 'load'},
    {'1': 'save', '3': 4, '4': 1, '5': 11, '6': '.common.v1.Rpc', '10': 'save'},
    {
      '1': 'actions',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.common.v1.Rpc',
      '10': 'actions'
    },
    {
      '1': 'fields',
      '3': 6,
      '4': 3,
      '5': 11,
      '6': '.common.v1.Field',
      '10': 'fields'
    },
  ],
};

/// Descriptor for `Step`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List stepDescriptor = $convert.base64Decode(
    'CgRTdGVwEg4KAmlkGAEgASgJUgJpZBIUCgV0aXRsZRgCIAEoCVIFdGl0bGUSIgoEbG9hZBgDIA'
    'EoCzIOLmNvbW1vbi52MS5ScGNSBGxvYWQSIgoEc2F2ZRgEIAEoCzIOLmNvbW1vbi52MS5ScGNS'
    'BHNhdmUSKAoHYWN0aW9ucxgFIAMoCzIOLmNvbW1vbi52MS5ScGNSB2FjdGlvbnMSKAoGZmllbG'
    'RzGAYgAygLMhAuY29tbW9uLnYxLkZpZWxkUgZmaWVsZHM=');

@$core.Deprecated('Use wizardDescriptor instead')
const Wizard$json = {
  '1': 'Wizard',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
    {
      '1': 'scope',
      '3': 3,
      '4': 1,
      '5': 14,
      '6': '.common.v1.Scope',
      '10': 'scope'
    },
    {
      '1': 'check',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.common.v1.Rpc',
      '10': 'check'
    },
    {
      '1': 'steps',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.common.v1.Step',
      '10': 'steps'
    },
    {'1': 'section', '3': 6, '4': 1, '5': 9, '10': 'section'},
  ],
};

/// Descriptor for `Wizard`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List wizardDescriptor = $convert.base64Decode(
    'CgZXaXphcmQSDgoCaWQYASABKAlSAmlkEhQKBXRpdGxlGAIgASgJUgV0aXRsZRImCgVzY29wZR'
    'gDIAEoDjIQLmNvbW1vbi52MS5TY29wZVIFc2NvcGUSJAoFY2hlY2sYBCABKAsyDi5jb21tb24u'
    'djEuUnBjUgVjaGVjaxIlCgVzdGVwcxgFIAMoCzIPLmNvbW1vbi52MS5TdGVwUgVzdGVwcxIYCg'
    'dzZWN0aW9uGAYgASgJUgdzZWN0aW9u');

@$core.Deprecated('Use adminManifestDescriptor instead')
const AdminManifest$json = {
  '1': 'AdminManifest',
  '2': [
    {'1': 'schema_version', '3': 1, '4': 1, '5': 13, '10': 'schemaVersion'},
    {'1': 'service', '3': 2, '4': 1, '5': 9, '10': 'service'},
    {'1': 'audience_path', '3': 3, '4': 1, '5': 9, '10': 'audiencePath'},
    {
      '1': 'wizards',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.common.v1.Wizard',
      '10': 'wizards'
    },
  ],
};

/// Descriptor for `AdminManifest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adminManifestDescriptor = $convert.base64Decode(
    'Cg1BZG1pbk1hbmlmZXN0EiUKDnNjaGVtYV92ZXJzaW9uGAEgASgNUg1zY2hlbWFWZXJzaW9uEh'
    'gKB3NlcnZpY2UYAiABKAlSB3NlcnZpY2USIwoNYXVkaWVuY2VfcGF0aBgDIAEoCVIMYXVkaWVu'
    'Y2VQYXRoEisKB3dpemFyZHMYBCADKAsyES5jb21tb24udjEuV2l6YXJkUgd3aXphcmRz');
