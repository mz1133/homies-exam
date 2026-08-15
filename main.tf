resource "azurerm_resource_group" "arg" {
  name     = var.azurerm_resource_group_name
  location = var.azurerm_resource_group_location
}

provider "azurerm" {
    features {}
}

resource "azurerm_service_plan" "asp" {
  name                = "HomiesServicePlanAzur"
  resource_group_name = azurerm_resource_group.arg.name
  location            = azurerm_resource_group.arg.location
  os_type             = var.service_plan_os_type
  sku_name            = var.service_plan_sku_name
}

resource "azurerm_linux_web_app" "alwa" {
  name                = "HomiesLinuxWebApp"
  resource_group_name = azurerm_resource_group.arg.name
  location            = azurerm_service_plan.asp.location
  service_plan_id     = azurerm_service_plan.asp.id

  site_config {
    application_stack {
      dotnet_version = var.dotnet_version
    }
    always_on = false
  }

  connection_string {
    name = "DefaultConnection"
    type = "SQLAzure"
    value = "Data Source=tcp:${azurerm_mssql_server.ams.fully_qualified_domain_name},1433;Initial Catalog=${azurerm_mssql_database.amsdb.name};User ID=${var.azurerm_mssql_server_administrator_login};Password=${var.azurerm_mssql_server_administrator_login_password};Trusted_Connection=False; MultipleActiveResultSets=True;"
  }
}

resource "azurerm_mssql_server" "ams" {
  name                         = "example-sqlserver"
  resource_group_name          = azurerm_resource_group.arg.name
  location                     = azurerm_resource_group.arg.location
  version                      = "12.0"
  administrator_login          = var.azurerm_mssql_server_administrator_login
  administrator_login_password = var.azurerm_mssql_server_administrator_login_password
}

resource "azurerm_mssql_database" "amsdb" {
  name         = "homies-sql-db"
  server_id    = azurerm_mssql_server.ams.id
  collation    = "SQL_Latin1_General_CP1_CI_AS"
  license_type = "LicenseIncluded"
  max_size_gb  = 2
  sku_name     = "S0"
  enclave_type = "VBS"
  zone_redundant = false
  storage_account_type = "Local"

  lifecycle {
    prevent_destroy = false
  }
}

resource "azurerm_mssql_firewall_rule" "amzdbfirewall" {
  name             = "FirewallRule1"
  server_id        = azurerm_mssql_server.amsdb.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

resource "azurerm_app_service_source_control" "aassourcecontrol" {
  app_id   = azurerm_linux_web_app.alwa.id
  repo_url = var.azurerm_app_service_source_control_url
  branch   = var.azurerm_app_service_source_control_branch
  use_manual_integration = true
}




