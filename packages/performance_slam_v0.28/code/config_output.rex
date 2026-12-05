parse arg file
say .json~fromJsonFile(file)["outputDir"]
::requires "json.cls"
