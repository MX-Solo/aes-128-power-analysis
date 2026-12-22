function P = pa_paths()
% Find the project root from this file's location, using data100/ as a marker.
% The reference code takes the input file names directly.
here = fileparts(mfilename('fullpath'));  % folder of this function
root = here;                       % start of the search
for i = 1:6                        % check at most six parent folders
    if isfolder(fullfile(root, 'data100'))  % is the data folder here?
        break;                     % stop at the first match
    end                            % end if
    root = fileparts(root);        % move one level up
end                                % end search
P.root    = root;                  % project root
P.data    = fullfile(root, 'data100');  % inputs
P.results = fullfile(root, 'data');  % JSON outputs
P.images  = fullfile(root, 'figures');  % figures
if ~isfolder(P.results), mkdir(P.results); end  % create results folder if needed
if ~isfolder(P.images),  mkdir(P.images);  end  % create figures folder if needed
end                                % end function
