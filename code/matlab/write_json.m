function write_json(path, data)
% Write a result structure as indented UTF-8 JSON, overwriting the old file.
txt = jsonencode(data, 'PrettyPrint', true);  % readable JSON text
fid = fopen(path, 'w', 'n', 'UTF-8');  % open for writing as UTF-8
if fid < 0                         % did opening fail?
    error('cannot open %s for writing', path);
end                                % end if
fwrite(fid, txt, 'char');          % write the text
fclose(fid);                       % close the file
end                                % end function
