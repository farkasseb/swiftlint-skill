# SwiftLint Rule Catalog

Validate against `swiftlint rules` or the repo before relying on counts/status.
Rule docs: `https://realm.github.io/SwiftLint/{identifier}.html`

D = default (enabled without config) | O = opt-in (must enable explicitly) | A = analyzer (requires `swiftlint analyze`)

## Core Rules (registered separately from built-in rules)
```
custom_rules                             D  (container for YAML regex rules)
superfluous_disable_command              D  (flags unnecessary disable comments)
```

## Idiomatic
```
anonymous_argument_in_multiline_closure   O
block_based_kvo                          D
convenience_type                         O
discouraged_assert                       O
discouraged_none_name                    O
discouraged_object_literal               O
discouraged_optional_boolean             O
discouraged_optional_collection          O
duplicate_imports                        D
explicit_acl                             O
explicit_enum_raw_value                  O
explicit_init                            O
explicit_top_level_acl                   O
explicit_type_interface                  O
extension_access_modifier                O
fallthrough                              O
fatal_error_message                      O
file_name                                O
file_name_no_space                       O
for_where                                D
force_cast                               D
force_try                                D
force_unwrapping                         O
function_default_parameter_at_end        O
generic_type_name                        D
implicitly_unwrapped_optional            O
is_disjoint                              D
joined_default_parameter                 O
legacy_cggeometry_functions              D
legacy_constant                          D
legacy_constructor                       D
legacy_hashing                           D
legacy_multiple                          O
legacy_nsgeometry_functions              D
legacy_objc_type                         O
legacy_random                            D
nimble_operator                          O
no_empty_block                           O
no_extension_access_modifier             O
no_fallthrough_only                      D
no_grouping_extension                    O
no_magic_numbers                         O
object_literal                           O
one_declaration_per_file                 O
pattern_matching_keywords                O
prefer_asset_symbols                     O
prefer_condition_list                    O
prefer_key_path                          O
prefer_nimble                            O
prefer_type_checking                     D
prefer_zero_over_explicit_init           O
private_over_fileprivate                 D
redundant_nil_coalescing                 O
redundant_objc_attribute                 D
redundant_set_access_control             D
redundant_string_enum_value              D
redundant_type_annotation                O
redundant_void_return                    D
return_value_from_void_function          O
shorthand_optional_binding               O  (was: if_let_shadowing)
static_operator                          O
static_over_final_class                  D
strict_fileprivate                       O
syntactic_sugar                          D
toggle_bool                              O
trailing_semicolon                       D
type_name                                D
unavailable_condition                    D
unavailable_function                     O
unneeded_break_in_switch                 D
unneeded_synthesized_initializer         D
untyped_error_in_catch                   O
unused_enumerated                        D
void_function_in_ternary                 D
xctfail_message                          D
xct_specific_matcher                     O
```

## Lint
```
accessibility_label_for_image            O
accessibility_trait_for_button           O
array_init                               O
async_without_await                      O
balanced_xctest_lifecycle                O
blanket_disable_command                  D
capture_variable                         A
class_delegate_protocol                  D
comment_spacing                          D
compiler_protocol_init                   D
deployment_target                        D
discarded_notification_center_observer   O
discouraged_default_parameter            O
discouraged_direct_init                  D
duplicate_conditions                     D
duplicate_enum_cases                     D
duplicated_key_in_dictionary_literal     D
dynamic_inline                           D
empty_xctest_method                      O
expiring_todo                            O
ibinspectable_in_extension               O
identical_operands                       O
incompatible_concurrency_annotation      O
invalid_swiftlint_command                D
local_doc_comment                        O
lower_acl_than_parent                    O
mark                                     D
missing_docs                             O
multiline_call_arguments                 O
non_optional_string_data_conversion      D
notification_center_detachment           D
ns_number_init_as_function_reference     D
nslocalizedstring_key                    O
nslocalizedstring_require_bundle         O
nsobject_prefer_isequal                  D
optional_data_string_conversion          D
orphaned_doc_comment                     D
overridden_super_call                    O
override_in_extension                    O
period_spacing                           O
private_action                           O
private_outlet                           O
private_subject                          O
private_swiftui_state                    O
private_unit_test                        D
prohibited_interface_builder             O
prohibited_super_call                    O
quick_discouraged_call                   O
quick_discouraged_focused_test           O
quick_discouraged_pending_test           O
raw_value_for_camel_cased_codable_enum   O
redundant_sendable                       D
required_deinit                          O
required_enum_case                       O
self_in_property_initialization          D
strong_iboutlet                          O
test_case_accessibility                  O
todo                                     D
typesafe_array_init                      A
unhandled_throwing_task                  O
unneeded_escaping                        O
unneeded_override                        D
unneeded_throws_rethrows                 O
unowned_variable_capture                 O
unused_closure_parameter                 D
unused_control_flow_label                D
unused_declaration                       A
unused_import                            A
unused_parameter                         O
unused_setter_value                      D
valid_ibinspectable                      D
weak_delegate                            O
yoda_condition                           O
```

## Metrics
```
closure_body_length                      O
cyclomatic_complexity                    D
enum_case_associated_values_count        O
file_length                              D
function_body_length                     D
function_parameter_count                 D
large_tuple                              D
line_length                              D
nesting                                  D
type_body_length                         D
```

## Performance
```
contains_over_filter_count               O
contains_over_filter_is_empty            O
contains_over_first_not_nil              O
contains_over_range_nil_comparison       O
empty_collection_literal                 O
empty_count                              O
empty_string                             O
final_test_case                          O
first_where                              O
flatmap_over_map_reduce                  O
last_where                               O
reduce_boolean                           D
reduce_into                              O
sorted_first_last                        O
```

## Style
```
attribute_name_spacing                   D
attributes                               O
closing_brace                            D
closure_end_indentation                  O
closure_parameter_position               D
closure_spacing                          O
collection_alignment                     O
colon                                    D
comma                                    D
comma_inheritance                        O
computed_accessors_order                  D
conditional_returns_on_newline           O
contrasted_opening_brace                 O
control_statement                        D
direct_return                            O
empty_enum_arguments                     D
empty_parameters                         D
empty_parentheses_with_trailing_closure  D
explicit_self                            A
file_header                              O
file_types_order                         O
function_name_whitespace                 D  (was: operator_whitespace)
identifier_name                          D  (was: variable_name)
implicit_getter                          D
implicit_optional_initialization         D  (was: redundant_optional_initialization)
implicit_return                          O
inclusive_language                        D
indentation_width                        O
leading_whitespace                       D
let_var_whitespace                       O
literal_expression_end_indentation       O
modifier_order                           O
multiline_arguments                      O
multiline_arguments_brackets             O
multiline_function_chains                O
multiline_literal_brackets               O
multiline_parameters                     O
multiline_parameters_brackets            O
multiple_closures_with_trailing_closure  D
no_space_in_method_call                  D
non_overridable_class_declaration        O
number_separator                         O
opening_brace                            D
operator_usage_whitespace                O
optional_enum_case_matching              O
prefer_self_in_static_references         O
prefer_self_type_over_type_of_self       O
prefixed_toplevel_constant               O
protocol_property_accessors_order        D
redundant_discardable_let                D
redundant_self                           O  (was: redundant_self_in_closure)
return_arrow_whitespace                  D
self_binding                             O
shorthand_argument                       O
shorthand_operator                       D
single_test_class                        O
sorted_enum_cases                        O
sorted_imports                           O
statement_position                       D
superfluous_else                         O
switch_case_alignment                    D
switch_case_on_newline                   O
trailing_closure                         O
trailing_comma                           D
trailing_newline                         D
trailing_whitespace                      D
type_contents_order                      O
unneeded_parentheses_in_closure_argument O
unused_optional_binding                  D
vertical_parameter_alignment             D
vertical_parameter_alignment_on_call     O
vertical_whitespace                      D
vertical_whitespace_between_cases        O
vertical_whitespace_closing_braces       O
vertical_whitespace_opening_braces       O
void_return                              D
```
