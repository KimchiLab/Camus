function mask_valid = CheckValidStructField(struct_var, field_name)

mask_valid = isfield(struct_var, field_name) && ~isempty(struct_var.(field_name));
