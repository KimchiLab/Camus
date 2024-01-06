function str_datetime = DateTimestamp(str_output)

if nargin > 0
    switch lower(str_output(1))
        case 'd'
            str_datetime = datestr(date, 'yyyymmdd');
        case 't'
            str_datetime = datestr(now, 'HHMMSS');
        otherwise
            str_datetime = [datestr(date, 'yyyymmdd') '-' datestr(now, 'HHMMSS')];
    end
else
    str_datetime = [datestr(date, 'yyyymmdd') '-' datestr(now, 'HHMMSS')];
end