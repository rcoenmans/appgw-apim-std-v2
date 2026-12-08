"""Static inventory checks only; these do not parse HCL or validate Azure behavior."""

from pathlib import Path
import re
import unittest


ROOT = Path(__file__).resolve().parents[1]
BICEP = ROOT / "infra" / "bicep"
TERRAFORM = ROOT / "infra" / "terraform"


class InfrastructureInventoryTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bicep = (BICEP / "main.bicep").read_text(encoding="utf-8")
        cls.variables = (TERRAFORM / "variables.tf").read_text(encoding="utf-8")
        cls.terraform = "\n".join(
            file.read_text(encoding="utf-8") for file in TERRAFORM.glob("*.tf")
        )
        cls.input_names = set(re.findall(r'variable "(\w+)"', cls.variables))

    def test_public_bicep_inputs_have_terraform_equivalents(self):
        names = set(re.findall(r"^param (\w+) ", self.bicep, re.MULTILINE))
        self.assertEqual(
            self.input_names, names | {"subscription_id", "resource_group_name"}
        )

    def test_variable_references_resolve_and_inputs_are_used(self):
        references = set(re.findall(r"\bvar\.(\w+)", self.terraform))
        self.assertEqual(references, self.input_names)

    def test_managed_resource_types_and_api_versions_are_represented(self):
        types = set()
        for file in (BICEP / "modules").glob("*.bicep"):
            types.update(
                re.findall(
                    r"resource \w+ '([^']+)' = (?!.*existing)",
                    file.read_text(encoding="utf-8"),
                )
            )
        terraform_types = set(
            re.findall(r'type\s*=\s*"(Microsoft\.[^"\n]+)"', self.terraform)
        )
        self.assertTrue(types)
        self.assertFalse(types - terraform_types, types - terraform_types)
        # The resource group and vault are deliberately data sources.
        for name in ("group", "vault"):
            self.assertIn(f'data "azapi_resource" "{name}"', self.terraform)
            self.assertNotIn(f'resource "azapi_resource" "{name}"', self.terraform)

    def test_example_inputs_exist(self):
        example = (TERRAFORM / "terraform.tfvars.example").read_text(encoding="utf-8")
        names = set(re.findall(r"^(\w+)\s*=", example, re.MULTILINE))
        self.assertFalse(names - self.input_names, names - self.input_names)
        self.assertTrue({"frontendPorts", "httpListeners", "probes"} <= names)

    def test_gateway_nullable_scalar_defaults(self):
        gateway = (TERRAFORM / "gateway.tf").read_text(encoding="utf-8")
        defaults = {
            "probe.interval": "30",
            "probe.timeout": "30",
            "probe.unhealthyThreshold": "3",
            "probe.pickHostNameFromBackendHttpSettings": "false",
            "setting.cookieBasedAffinity": '"Disabled"',
            "setting.pickHostNameFromBackendAddress": "false",
            "setting.port": "80",
            "setting.protocol": '"Http"',
            "setting.probeEnabled": "false",
            "setting.requestTimeout": "30",
            "listener.protocol": '"Http"',
            'listener.protocol == "Https" && listener.requireServerNameIndication': "false",
            "rule.priority": "1000",
        }
        for expression, default in defaults.items():
            with self.subTest(expression=expression):
                self.assertIn(f"coalesce(try({expression}, null), {default})", gateway)


if __name__ == "__main__":
    unittest.main()
