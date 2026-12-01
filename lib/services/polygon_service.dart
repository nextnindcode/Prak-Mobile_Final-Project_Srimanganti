import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:web3dart/web3dart.dart';
import 'package:http/http.dart' as http;

import 'contract_abi.dart';

class PolygonService {
  String get rpcUrl => dotenv.env['RPC_URL'] ?? '';

  String get contractAddress => dotenv.env['CONTRACT_ADDRESS'] ?? '';

  int get chainId => int.tryParse(dotenv.env['CHAIN_ID'] ?? '') ?? 0;

  String get privateKey => dotenv.env['TEST_PRIVATE_KEY'] ?? '';

  void _validasiKonfigurasi() {
    if (rpcUrl.isEmpty || contractAddress.isEmpty) {
      throw Exception('RPC_URL atau CONTRACT_ADDRESS belum dikonfigurasi.');
    }

    if (chainId != 80002) {
      throw Exception('Chain ID tidak sesuai. Gunakan Polygon Amoy (80002).');
    }

    if (!RegExp(r'^0x[a-fA-F0-9]{40}$').hasMatch(contractAddress)) {
      throw Exception('Format alamat kontrak tidak valid.');
    }
  }

  DeployedContract _buatKontrak() {
    return DeployedContract(
      ContractAbi.fromJson(contractAbi, 'TiketKeraton'),
      EthereumAddress.fromHex(contractAddress),
    );
  }

  // Mengecek koneksi jaringan dan smart contract.
  Future<Map<String, dynamic>> cekKoneksiKontrak() async {
    _validasiKonfigurasi();

    final httpClient = http.Client();
    final client = Web3Client(rpcUrl, httpClient);

    try {
      final networkId = await client.getNetworkId();

      if (networkId != chainId) {
        throw Exception(
          'Jaringan tidak sesuai. '
          'Diharapkan $chainId, ditemukan $networkId.',
        );
      }

      final contract = EthereumAddress.fromHex(contractAddress);
      final code = await client.getCode(contract);

      if (code.isEmpty) {
        throw Exception('Tidak ditemukan smart contract pada alamat tersebut.');
      }

      final deployedContract = _buatKontrak();

      final hargaResult = await client.call(
        contract: deployedContract,
        function: deployedContract.function('hargaTiket'),
        params: [],
      );

      final ownerResult = await client.call(
        contract: deployedContract,
        function: deployedContract.function('owner'),
        params: [],
      );

      return {
        'connected': true,
        'networkId': networkId,
        'contractAddress': contractAddress,
        'contractFound': true,
        'hargaTiketWei': hargaResult.first.toString(),
        'owner': ownerResult.first.toString(),
      };
    } finally {
      await client.dispose();
      httpClient.close();
    }
  }

  Future<Map<String, dynamic>> cekBatasWallet() async {
    _validasiKonfigurasi();

    final httpClient = http.Client();
    final client = Web3Client(rpcUrl, httpClient);

    try {
      final credentials = EthPrivateKey.fromHex(
        privateKey.startsWith('0x') ? privateKey.substring(2) : privateKey,
      );

      final contract = _buatKontrak();

      final maxResult = await client.call(
        contract: contract,
        function: contract.function('maxPerWallet'),
        params: [],
      );

      final jumlahResult = await client.call(
        contract: contract,
        function: contract.function('jumlahTiket'),
        params: [credentials.address],
      );

      final maxPerWallet = (maxResult.first as BigInt).toInt();
      final jumlahTiket = (jumlahResult.first as BigInt).toInt();

      return {
        'wallet': credentials.address.hex,
        'maxPerWallet': maxPerWallet,
        'jumlahTiket': jumlahTiket,
        'sisaKuota': maxPerWallet - jumlahTiket,
      };
    } finally {
      await client.dispose();
      httpClient.close();
    }
  }

  // Melakukan pembelian tiket melalui smart contract.
  Future<String> beliTiketOnChain({
    required BigInt totalHargaWei,
    required int jumlahTiket,
  }) async {
    _validasiKonfigurasi();

    if (jumlahTiket <= 0) {
      throw Exception('Jumlah tiket harus lebih dari 0.');
    }

    if (totalHargaWei <= BigInt.zero) {
      throw Exception('Total harga tiket tidak valid.');
    }

    if (privateKey.isEmpty) {
      throw Exception('TEST_PRIVATE_KEY belum dikonfigurasi.');
    }

    final key = privateKey.startsWith('0x')
        ? privateKey.substring(2)
        : privateKey;

    if (!RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(key)) {
      throw Exception('Format TEST_PRIVATE_KEY tidak valid.');
    }

    final httpClient = http.Client();
    final client = Web3Client(rpcUrl, httpClient);

    try {
      final networkId = await client.getNetworkId();

      if (networkId != chainId) {
        throw Exception(
          'Jaringan tidak sesuai. '
          'Diharapkan $chainId, ditemukan $networkId.',
        );
      }

      final contractAddressObject = EthereumAddress.fromHex(contractAddress);

      final code = await client.getCode(contractAddressObject);

      if (code.isEmpty) {
        throw Exception(
          'Smart contract tidak ditemukan pada jaringan Polygon Amoy.',
        );
      }

      final credentials = EthPrivateKey.fromHex(key);
      final contract = _buatKontrak();
      final function = contract.function('beliTiket');

      final gasPrice = await client.getGasPrice();

      final txHash = await client.sendTransaction(
        credentials,
        Transaction.callContract(
          contract: contract,
          function: function,
          parameters: [BigInt.from(jumlahTiket)],
          value: EtherAmount.inWei(totalHargaWei),
          gasPrice: gasPrice,
        ),
        chainId: chainId,
        fetchChainIdFromNetworkId: false,
      );

      return txHash;
    } catch (e) {
      throw Exception('Gagal melakukan transaksi blockchain: $e');
    } finally {
      await client.dispose();
      httpClient.close();
    }
  }
}
