/* cap input rows for the captured run */
options obs=100;

/* the original script points this fileref at a hardcoded local path
   (C:\Users\sandovall2\Downloads\test1.txt); here it resolves to a
   scratch file that script.sas populates itself, since only
   script.sas + autoexec.sas travel with this bundle */
filename copyfile TEMP;
