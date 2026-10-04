# SwiftLint rule catalog

Generated from SwiftLint 0.65.1 source by `scripts/generate-rules.py` and checked against that release's `swiftlint rules` output. Do not edit by hand.

256 rules: 102 default (D), 149 opt-in (O), 5 analyzer (A, run with `swiftlint analyze`). `fix` means the rule supports correction: `swiftlint lint --fix` for lint rules, `swiftlint analyze --fix` for analyzer rules. Deprecated aliases still resolve but should be renamed.

If the installed SwiftLint differs, trust `swiftlint rules` (or `swiftlint rules <id>` for one rule's options) over this file. Online docs: `https://realm.github.io/SwiftLint/<identifier>.html`.

```
accessibility_label_for_image             O  lint
accessibility_trait_for_button            O  lint
anonymous_argument_in_multiline_closure   O  idiomatic
array_init                                O  lint
async_without_await                       O  lint        fix
attribute_name_spacing                    D  style       fix
attributes                                O  style
balanced_xctest_lifecycle                 O  lint
blanket_disable_command                   D  lint
block_based_kvo                           D  idiomatic
capture_variable                          A  lint
class_delegate_protocol                   D  lint
closing_brace                             D  style       fix
closure_body_length                       O  metrics
closure_end_indentation                   O  style       fix
closure_parameter_position                D  style
closure_spacing                           O  style       fix
collection_alignment                      O  style
colon                                     D  style       fix
comma                                     D  style       fix
comma_inheritance                         O  style       fix
comment_spacing                           D  lint        fix
compiler_protocol_init                    D  lint
computed_accessors_order                  D  style
conditional_returns_on_newline            O  style
contains_over_filter_count                O  performance
contains_over_filter_is_empty             O  performance
contains_over_first_not_nil               O  performance
contains_over_range_nil_comparison        O  performance
contrasted_opening_brace                  O  style       fix
control_statement                         D  style       fix
convenience_type                          O  idiomatic
custom_rules                              D  style
cyclomatic_complexity                     D  metrics
deployment_target                         D  lint
direct_return                             O  style       fix
discarded_notification_center_observer    O  lint
discouraged_assert                        O  idiomatic
discouraged_default_parameter             O  lint
discouraged_direct_init                   D  lint
discouraged_none_name                     O  idiomatic
discouraged_object_literal                O  idiomatic
discouraged_optional_boolean              O  idiomatic
discouraged_optional_collection           O  idiomatic
duplicate_conditions                      D  lint
duplicate_enum_cases                      D  lint
duplicate_imports                         D  idiomatic   fix
duplicated_key_in_dictionary_literal      D  lint
dynamic_inline                            D  lint
empty_collection_literal                  O  performance
empty_count                               O  performance fix
empty_enum_arguments                      D  style       fix
empty_parameters                          D  style       fix
empty_parentheses_with_trailing_closure   D  style       fix
empty_string                              O  performance
empty_xctest_method                       O  lint
enum_case_associated_values_count         O  metrics
expiring_todo                             O  lint
explicit_acl                              O  idiomatic
explicit_enum_raw_value                   O  idiomatic
explicit_init                             O  idiomatic   fix
explicit_self                             A  style       fix
explicit_top_level_acl                    O  idiomatic
explicit_type_interface                   O  idiomatic
extension_access_modifier                 O  idiomatic
fallthrough                               O  idiomatic
fatal_error_message                       O  idiomatic
file_header                               O  style
file_length                               D  metrics
file_name                                 O  idiomatic
file_name_no_space                        O  idiomatic
file_types_order                          O  style
final_test_case                           O  performance fix
first_where                               O  performance
flatmap_over_map_reduce                   O  performance
for_where                                 D  idiomatic
force_cast                                D  idiomatic
force_try                                 D  idiomatic
force_unwrapping                          O  idiomatic
function_body_length                      D  metrics
function_default_parameter_at_end         O  idiomatic
function_name_whitespace                  D  style       fix  alias: operator_whitespace
function_parameter_count                  D  metrics
generic_type_name                         D  idiomatic
ibinspectable_in_extension                O  lint
identical_operands                        O  lint
identifier_name                           D  style            alias: variable_name
implicit_getter                           D  style
implicit_optional_initialization          D  style       fix  alias: redundant_optional_initialization
implicit_return                           O  style       fix
implicitly_unwrapped_optional             O  idiomatic
inclusive_language                        D  style
incompatible_concurrency_annotation       O  lint        fix
indentation_width                         O  style
invalid_swiftlint_command                 D  lint
invisible_character                       D  lint        fix
is_disjoint                               D  idiomatic
joined_default_parameter                  O  idiomatic   fix
large_tuple                               D  metrics
last_where                                O  performance
leading_whitespace                        D  style       fix
legacy_cggeometry_functions               D  idiomatic   fix
legacy_constant                           D  idiomatic   fix
legacy_constructor                        D  idiomatic   fix
legacy_hashing                            D  idiomatic
legacy_multiple                           O  idiomatic
legacy_nsgeometry_functions               D  idiomatic   fix
legacy_objc_type                          O  idiomatic
legacy_random                             D  idiomatic
legacy_swiftui_aspect_ratio               D  idiomatic   fix
legacy_uigraphics_function                O  idiomatic
let_var_whitespace                        O  style
line_length                               D  metrics
literal_expression_end_indentation        O  style       fix
local_doc_comment                         O  lint
lower_acl_than_parent                     O  lint        fix
mark                                      D  lint        fix
missing_docs                              O  lint
modifier_order                            O  style       fix
multiline_arguments                       O  style
multiline_arguments_brackets              O  style
multiline_call_arguments                  O  style
multiline_function_chains                 O  style
multiline_literal_brackets                O  style
multiline_parameters                      O  style
multiline_parameters_brackets             O  style
multiple_closures_with_trailing_closure   D  style
nesting                                   D  metrics
nimble_operator                           O  idiomatic   fix
no_empty_block                            O  idiomatic
no_extension_access_modifier              O  idiomatic
no_fallthrough_only                       D  idiomatic
no_grouping_extension                     O  idiomatic
no_magic_numbers                          O  idiomatic
no_space_in_method_call                   D  style       fix
non_optional_string_data_conversion       D  lint
non_overridable_class_declaration         O  style       fix
notification_center_detachment            D  lint
ns_number_init_as_function_reference      D  lint
nslocalizedstring_key                     O  lint
nslocalizedstring_require_bundle          O  lint
nsobject_prefer_isequal                   D  lint
number_separator                          O  style       fix
object_literal                            O  idiomatic
one_declaration_per_file                  O  idiomatic
opening_brace                             D  style       fix
operator_usage_whitespace                 O  style       fix
optional_data_string_conversion           D  lint
optional_enum_case_matching               O  style       fix
orphaned_doc_comment                      D  lint
overridden_super_call                     O  lint
override_in_extension                     O  lint
pattern_matching_keywords                 O  idiomatic
period_spacing                            O  style       fix
prefer_asset_symbols                      O  idiomatic
prefer_condition_list                     O  idiomatic   fix
prefer_key_path                           O  idiomatic   fix
prefer_nimble                             O  idiomatic
prefer_self_in_static_references          O  style       fix
prefer_self_type_over_type_of_self        O  style       fix
prefer_type_checking                      D  idiomatic   fix
prefer_zero_over_explicit_init            O  idiomatic   fix
prefixed_toplevel_constant                O  style
private_action                            O  lint
private_outlet                            O  lint
private_over_fileprivate                  D  idiomatic   fix
private_subject                           O  lint
private_swiftui_state                     O  lint        fix
private_unit_test                         D  lint        fix
prohibited_interface_builder              O  lint
prohibited_super_call                     O  lint
protocol_property_accessors_order         D  style       fix
quick_discouraged_call                    O  lint
quick_discouraged_focused_test            O  lint
quick_discouraged_pending_test            O  lint
raw_value_for_camel_cased_codable_enum    O  lint
reduce_boolean                            D  performance
reduce_into                               O  performance
redundant_discardable_let                 D  style       fix
redundant_final                           O  idiomatic   fix
redundant_nil_coalescing                  O  idiomatic   fix
redundant_objc_attribute                  D  idiomatic   fix
redundant_self                            O  style       fix  alias: redundant_self_in_closure
redundant_sendable                        D  lint        fix
redundant_set_access_control              D  idiomatic
redundant_string_enum_value               D  idiomatic
redundant_type_annotation                 O  idiomatic   fix
redundant_void_return                     D  idiomatic   fix
required_deinit                           O  lint
required_enum_case                        O  lint
return_arrow_whitespace                   D  style       fix
return_value_from_void_function           O  idiomatic   fix
self_binding                              O  style       fix
self_in_property_initialization           D  lint
shorthand_argument                        O  style
shorthand_operator                        D  style
shorthand_optional_binding                O  idiomatic   fix  alias: if_let_shadowing
single_test_class                         O  style
sorted_enum_cases                         O  style
sorted_first_last                         O  performance
sorted_imports                            O  style       fix
statement_position                        D  style       fix
static_operator                           O  idiomatic
static_over_final_class                   D  idiomatic
strict_fileprivate                        O  idiomatic
strong_iboutlet                           O  lint        fix
superfluous_disable_command               D  lint
superfluous_else                          O  style       fix
switch_case_alignment                     D  style
switch_case_on_newline                    O  style
syntactic_sugar                           D  idiomatic   fix
test_case_accessibility                   O  lint        fix
todo                                      D  lint
toggle_bool                               O  idiomatic   fix
trailing_closure                          O  style       fix
trailing_comma                            D  style       fix
trailing_newline                          D  style       fix
trailing_semicolon                        D  idiomatic   fix
trailing_whitespace                       D  style       fix
type_body_length                          D  metrics
type_contents_order                       O  style
type_name                                 D  idiomatic
typesafe_array_init                       A  lint
unavailable_condition                     D  idiomatic
unavailable_function                      O  idiomatic
unhandled_throwing_task                   O  lint
unneeded_break_in_switch                  D  idiomatic   fix
unneeded_escaping                         O  lint        fix
unneeded_override                         D  lint        fix
unneeded_parentheses_in_closure_argument  O  style       fix
unneeded_synthesized_initializer          D  idiomatic   fix
unneeded_throws_rethrows                  O  lint        fix
unowned_variable_capture                  O  lint
untyped_error_in_catch                    O  idiomatic   fix
unused_closure_parameter                  D  lint        fix
unused_control_flow_label                 D  lint        fix
unused_declaration                        A  lint
unused_enumerated                         D  idiomatic
unused_import                             A  lint        fix
unused_optional_binding                   D  style
unused_parameter                          O  lint        fix
unused_setter_value                       D  lint
valid_ibinspectable                       D  lint
variable_shadowing                        O  lint
vertical_parameter_alignment              D  style
vertical_parameter_alignment_on_call      O  style
vertical_whitespace                       D  style       fix
vertical_whitespace_between_cases         O  style       fix
vertical_whitespace_closing_braces        O  style       fix
vertical_whitespace_opening_braces        O  style       fix
void_function_in_ternary                  D  idiomatic
void_return                               D  style       fix
weak_delegate                             O  lint
xct_specific_matcher                      O  idiomatic
xctfail_message                           D  idiomatic
yoda_condition                            O  lint
```
