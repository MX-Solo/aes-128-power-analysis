function key_hex = hexkey(key)
% Format key bytes as uppercase two-digit hex with a leading zero.
key_hex = strjoin(arrayfun(@(x) sprintf('%02X', x), key, 'UniformOutput', false), ' ');
end                                % end function
