/* Adapted from sas_to_box_api.sas (lorenasandoval88/SAS_Box_API) —
   the "UPLOAD LOCAL FILE TO BOX" section that builds a raw
   multipart/form-data request body byte-by-byte before POSTing it
   to the Box API.

   The original reads a hardcoded local file
   (C:\Users\sandovall2\Downloads\test1.txt) and POSTs the resulting
   body to https://upload.box.com/api/2.0/files/content. Here the
   file is written inline with a DATA step (script.sas is the only
   thing the runner sends, so there is no sibling file to point at)
   and the proc http call is left out — everything upstream of the
   network call is exercised unmodified: the multipart boundary
   construction, the byte-level file copy via recfm=n / $CHAR1.,
   and the fopen/fread/finfo/fclose file-size computation. */

/* stand-in for the local file the original script uploads */
data _null_;
  file copyfile;
  put "sample upload payload";
  put "line two of the file";
  put "line three";
run;

filename request TEMP ;
%let boundary=foobar;
%let boxfolderID=133596945131;
%let updestfile=upload3.txt;

filename resptext temp;
filename resphdrs temp;

*box.com upload require json two parts for multipart/form-data;

data _null_;
    file request termstr=CRLF;
    if _n_ = 1 then do;
        put "--&boundary";
        put 'Content-Disposition: form-data; name="attributes"';
        put ;
        put '{"name":"' "&updestfile" '", "parent":{"id":"' "&boxfolderID" '"}}';
        put "--&boundary";
        put 'Content-Disposition: form-data; name="file"; filename="' "&updestfile" '"';
        put "Content-Type: application/vnd.ms-excel";

       put ;
      end;
run;
data _null_;
    file request mod recfm=n;
    infile copyfile recfm=n;
    input c $CHAR1.;
    put c $CHAR1. @@;
run;

data _null_;
    file request mod termstr=CRLF;
    put "--&boundary--";
run;

data _null_;
    length bytes $1024;
    fid = fopen("request");
    rc = fread(fid);
    bytes = finfo(fid, 'File Size (bytes)');
    call symput("FileSize",trim(bytes));
    rc = fclose(fid);
    put bytes;
  run;

%put NOTE: multipart body assembled for boxfolderID=&boxfolderID, updestfile=&updestfile, FileSize=&FileSize bytes.;

/* Read the assembled body back and print it, so the listing shows the
   exact bytes that sas_to_box_api.sas would have handed to proc http. */
data _null_;
  infile request recfm=n;
  input c $CHAR1.;
  put c $CHAR1. @@;
run;
