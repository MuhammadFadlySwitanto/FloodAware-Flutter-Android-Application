// package com.floodaware.flood_aware;

// import android.graphics.Bitmap;
// import android.graphics.drawable.Icon;
// import android.os.Build;
// import androidx.core.app.NotificationCompat;

// public class CustomBigPictureStyle extends NotificationCompat.BigPictureStyle {
//     @SuppressWarnings("deprecation")
//     @Override
//     public NotificationCompat.BigPictureStyle bigLargeIcon(Bitmap b) {
//         if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
//             return super.bigLargeIcon((Icon)null);
//         } else {
//             return super.bigLargeIcon(b);
//         }
//     }
// }