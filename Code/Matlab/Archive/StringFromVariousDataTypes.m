function str_text = StringFromVariousDataTypes(data)

if isnumeric(data) || islogical(data)
    str_text = num2str(data);
elseif ischar(data)
    str_text = data;
elseif iscell(data)
    str_text = StringFromVariousDataTypes(data{1});
elseif iscategorical(data)
    str_text = char(data);
elseif isstring(data)
    str_text = char(data);
else
    fprintf('Unrecognized data type to try to convert to string in %s!n', mfilename);
end

