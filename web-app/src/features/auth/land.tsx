import { motion } from "framer-motion";
import { useNavigate } from "react-router-dom";

function Land() {
    const navigate = useNavigate();

    return (
        <div className="relative min-h-screen flex flex-col bg-gradient-to-b from-green-50 via-white to-green-100 text-gray-800 overflow-hidden">
            {/* 🌿 Navbar */}
            <nav className="flex justify-between items-center px-6 sm:px-12 py-6 backdrop-blur-md bg-white/40 shadow-sm">
                <h1 className="text-2xl sm:text-3xl font-bold text-green-600">
                    Ku Community
                </h1>

                <motion.button
                    onClick={() => navigate("/login")}
                    whileHover={{ scale: 1.1 }}
                    whileTap={{ scale: 0.95 }}
                    className="bg-green-500 text-white px-5 py-2 rounded-full shadow-md hover:bg-green-600 transition"
                >
                    เข้าสู่ระบบ
                </motion.button>
            </nav>

            {/* 💬 Hero Section */}
            <main className="flex flex-col items-center justify-center flex-1 text-center p-6 sm:p-12 z-10">
                <motion.h1
                    className="text-4xl sm:text-6xl md:text-7xl font-extrabold mb-4 tracking-wide"
                    initial={{ opacity: 0, y: -20 }}
                    animate={{ opacity: 1, y: 0 }}
                    transition={{ duration: 1 }}
                >
                    <motion.span
                        className="inline-block"
                        animate={{ rotate: [0, 20, -20, 20, 0] }}
                        transition={{ repeat: Infinity, duration: 2, ease: "easeInOut" }}
                    >
                        👋
                    </motion.span>{" "}
                    ยินดีต้อนรับสู่{" "}
                    <span className="text-green-600">Ku Com</span>
                </motion.h1>

                <motion.p
                    className="text-base sm:text-lg md:text-xl text-gray-700 max-w-2xl mb-8 leading-relaxed"
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    transition={{ delay: 0.5, duration: 1 }}
                >
                    เชื่อมต่อ แบ่งปันไอเดีย และทำงานร่วมกันได้อย่างราบรื่นกับ{" "}
                    <span className="font-semibold text-green-700">Ku Com</span> — พื้นที่รวมชุมชนของคุณ ไม่ว่าจะเป็นในมหาวิทยาลัยหรือในอุตสาหกรรม ทั้งหมดในที่เดียว
                </motion.p>

                {/* 📱 Download Button */}
                <div className="flex flex-col sm:flex-row gap-4">
                    <motion.a
                        href="http://45.144.166.252:46602/uploads/kucom.apk"
                        target="_blank" // ✅ open in new tab
                        rel="noopener noreferrer" // ✅ security best practice
                        whileHover={{ scale: 1.05 }}
                        whileTap={{ scale: 0.95 }}
                        className="flex items-center gap-2 bg-green-500 text-white px-6 py-3 rounded-full font-semibold shadow-lg hover:bg-green-600 hover:shadow-xl transition-all"
                    >
                        <span className="text-xl">⬇️</span> ดาวน์โหลด Android APK
                    </motion.a>
                </div>
            </main>

            {/* 🟢 Floating Background Circles */}
            <div className="absolute inset-0 overflow-hidden -z-10">
                {[...Array(12)].map((_, i) => (
                    <motion.div
                        key={i}
                        className="absolute bg-green-200 rounded-full"
                        style={{
                            width: Math.random() * 60 + 40,
                            height: Math.random() * 60 + 40,
                            top: Math.random() * 90 + "%",
                            left: Math.random() * 90 + "%",
                            opacity: 0.25,
                        }}
                        animate={{
                            y: [0, -15, 0],
                            x: [0, 10, 0],
                            scale: [1, 1.1, 1],
                        }}
                        transition={{
                            duration: Math.random() * 5 + 4,
                            repeat: Infinity,
                            ease: "easeInOut",
                        }}
                    />
                ))}
            </div>
        </div>
    );
}

export default Land;
