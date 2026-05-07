source(output(
		CustomerID as string,
		CompanyName as string,
		ContactName as string,
		ContactTitle as string,
		Address as string,
		City as string,
		Region as string,
		PostalCode as string,
		Country as string,
		Phone as string,
		Fax as string
	),
	allowSchemaDrift: true,
	validateSchema: false,
	ignoreNoFilesFound: false) ~> SourceCustomers
SourceCustomers filter(!isNull(CompanyName) && !isNull(CustomerID)) ~> FilterValidCustomers
FilterValidCustomers derive(Country = upper(Country),
		Region = iif(isNull(Region), 'N/A', Region),
		nombre_contacto_upper = upper(ContactName),
		ubicacion_completa = concat(City, ', ', Country),
		fecha_carga = currentTimestamp()) ~> AddMetadataCustomers
AddMetadataCustomers sink(allowSchemaDrift: true,
	validateSchema: false,
	format: 'parquet',
	partitionFileNames:['customers_clean.parquet'],
	truncate: true,
	umask: 0022,
	preCommands: [],
	postCommands: [],
	skipDuplicateMapInputs: true,
	skipDuplicateMapOutputs: true,
	partitionBy('hash', 1)) ~> SinkCustomersCurated